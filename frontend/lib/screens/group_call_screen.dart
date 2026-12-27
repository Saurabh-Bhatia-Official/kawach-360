import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/category_dialog.dart';
import '../widgets/common_widgets.dart';

/// Simplified, emergency-first Group Call screen.
///
/// - When picking a group: displays clean group name cards (+ Add Group).
/// - While calling inside a group: hides all other categories and shows ONLY
///   the active group name, with a prominent "Call Group at Once" button
///   (launches the group's configured conference bridge/room link & copies
///   invites — never silently auto-dials multiple PSTN numbers) plus a
///   drag-and-drop reorderable call queue for step-by-step calling.
class GroupCallScreen extends StatefulWidget {
  final int? initialCategoryId;
  final bool embedded;

  const GroupCallScreen({
    super.key,
    this.initialCategoryId,
    this.embedded = false,
  });

  @override
  State<GroupCallScreen> createState() => _GroupCallScreenState();
}

enum _MemberOutcome {
  pending,
  handedOff,
  completed,
  noAnswer,
  failed,
  skipped,
}

class _GroupCallScreenState extends State<GroupCallScreen> {
  int? _selectedCategoryId;
  int _activeIndex = 0;
  bool _callingInProgress = false;

  final Map<int, _MemberOutcome> _outcomes = {};
  final Map<int, int?> _callHistoryIds = {};

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
  }

  void _enterGroup(int categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
      _activeIndex = 0;
      _outcomes.clear();
      _callHistoryIds.clear();
    });
  }

  void _leaveGroup() {
    setState(() {
      _selectedCategoryId = null;
      _activeIndex = 0;
      _outcomes.clear();
      _callHistoryIds.clear();
    });
  }

  _MemberOutcome _outcomeFor(int contactId) =>
      _outcomes[contactId] ?? _MemberOutcome.pending;

  bool _isHandled(_MemberOutcome o) => o != _MemberOutcome.pending;

  int _findNextPendingIndex(List<Contact> queue, int fromIndex) {
    for (int i = fromIndex + 1; i < queue.length; i++) {
      if (!_isHandled(_outcomeFor(queue[i].id))) return i;
    }
    for (int i = 0; i < queue.length; i++) {
      if (!_isHandled(_outcomeFor(queue[i].id))) return i;
    }
    return fromIndex.clamp(0, queue.isEmpty ? 0 : queue.length - 1);
  }

  Future<void> _callContact(
    Contact contact,
    String categoryName,
    List<Contact> queue, {
    bool useAlternativeNumber = false,
  }) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _callingInProgress = true);
    try {
      final outcome = await state.callSingleContact(
        contact,
        useAlternativeNumber: useAlternativeNumber,
        notes: 'Group call: $categoryName',
      );
      if (!mounted) return;

      final mapped = switch (outcome.callStatus.toUpperCase()) {
        'COMPLETED' => _MemberOutcome.completed,
        'FAILED' || 'UNSUPPORTED' => _MemberOutcome.failed,
        'CANCELLED' => _MemberOutcome.noAnswer,
        _ => _MemberOutcome.handedOff,
      };

      setState(() {
        _outcomes[contact.id] = mapped;
        _callHistoryIds[contact.id] = outcome.callHistoryId;
        final idx = queue.indexWhere((c) => c.id == contact.id);
        if (idx >= 0) _activeIndex = idx;
      });

      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: mapped == _MemberOutcome.failed
              ? AppTheme.warningAmber
              : AppTheme.callEmerald,
          content: Text(
            '${outcome.contactName} (${outcome.phoneNumber}) — ${outcome.message}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Could not initiate call: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _callingInProgress = false);
    }
  }

  Future<void> _markOutcome(
    Contact contact,
    _MemberOutcome outcome,
    List<Contact> queue,
    String categoryName,
  ) async {
    final state = context.read<AppState>();
    final historyId = _callHistoryIds[contact.id];
    if (historyId != null && outcome != _MemberOutcome.skipped) {
      final backendStatus = switch (outcome) {
        _MemberOutcome.completed => 'COMPLETED',
        _MemberOutcome.noAnswer => 'CANCELLED',
        _MemberOutcome.failed => 'FAILED',
        _ => 'HANDED_OFF',
      };
      try {
        await state.updateCallStatus(
          historyId,
          backendStatus,
          notes: 'Group call: $categoryName',
        );
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _outcomes[contact.id] = outcome;
      _activeIndex = _findNextPendingIndex(queue, _activeIndex);
    });
  }

  Future<void> _startGroupCallAtOnce(
    ContactCategory category,
    List<Contact> queue,
  ) async {
    final hasLink = (category.conferenceLink ?? '').trim().isNotEmpty;
    if (!hasLink) {
      // Prompt user to add a conference bridge/room link so 1-click calling works.
      await showCategoryDialog(context, existing: category);
      return;
    }

    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _callingInProgress = true);
    try {
      final outcome = await state.startConferenceBridgeCall(category, queue);
      if (!mounted) return;
      final ok = outcome.callStatus == 'HANDED_OFF' ||
          outcome.callStatus == 'COMPLETED';
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppTheme.callEmerald : AppTheme.warningAmber,
          content: Text('${category.name} — ${outcome.message}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Could not start group call: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _callingInProgress = false);
    }
  }

  Future<void> _sendGroupSms(
    ContactCategory category,
    List<Contact> queue,
  ) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _callingInProgress = true);
    try {
      final outcome = await state.sendGroupSms(category, queue);
      if (!mounted) return;
      final ok = outcome.callStatus == 'HANDED_OFF' ||
          outcome.callStatus == 'COMPLETED';
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppTheme.callEmerald : AppTheme.warningAmber,
          content: Text('${category.name} SMS — ${outcome.message}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Could not open group SMS: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _callingInProgress = false);
    }
  }

  Future<void> _copyConferenceInvite(
    ContactCategory category,
    List<Contact> queue,
  ) async {
    final state = context.read<AppState>();
    final link = (category.conferenceLink ?? '').trim();
    if (link.isEmpty) return;
    final invite = state.callingService.buildConferenceInviteText(
      groupName: category.name,
      conferenceLink: link,
      members: queue
          .map((c) => (name: c.name, phoneNumber: c.phoneNumber))
          .toList(),
    );
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: invite));
    messenger.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Group invite & numbers copied to clipboard.'),
      ),
    );
  }

  void _resetSession({bool onlyUnanswered = false, required List<Contact> queue}) {
    setState(() {
      if (onlyUnanswered) {
        for (final c in queue) {
          if (_outcomeFor(c.id) != _MemberOutcome.completed) {
            _outcomes[c.id] = _MemberOutcome.pending;
          }
        }
        _activeIndex = _findNextPendingIndex(queue, -1);
      } else {
        _outcomes.clear();
        _callHistoryIds.clear();
        _activeIndex = 0;
      }
    });
  }

  Future<void> _onReorderQueue(
    ContactCategory activeCat,
    List<Contact> queue,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final reordered = [...queue];
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    await context.read<AppState>().reorderGroupContacts(
          activeCat.id,
          reordered.map((c) => c.id).toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.categories.isEmpty) {
      return const Center(child: Text('No groups available.'));
    }

    final hasValidSelection = _selectedCategoryId != null &&
        state.categories.any((c) => c.id == _selectedCategoryId);

    // Picker view: clean list of group names only
    if (!hasValidSelection) {
      final pickerBody = _buildGroupPicker(context, state);
      if (widget.embedded) return pickerBody;
      return Scaffold(
        appBar: AppBar(title: const Text('Group Call')),
        body: pickerBody,
      );
    }

    // Active calling view: show ONLY the selected group name (all other categories hidden!)
    final activeCat =
        state.categories.firstWhere((c) => c.id == _selectedCategoryId);
    final queue = state.filterContacts(categoryId: activeCat.id);
    final catColor = AppTheme.parseHex(activeCat.colorHex);
    final safeIndex =
        queue.isEmpty ? 0 : _activeIndex.clamp(0, queue.length - 1);
    final currentContact = queue.isEmpty ? null : queue[safeIndex];
    final completedCount = queue
        .where((c) => _outcomeFor(c.id) == _MemberOutcome.completed)
        .length;
    final handledCount =
        queue.where((c) => _isHandled(_outcomeFor(c.id))).length;
    final allHandled = queue.isNotEmpty && handledCount == queue.length;
    final progress = queue.isEmpty ? 0.0 : handledCount / queue.length;
    final hasLink = (activeCat.conferenceLink ?? '').trim().isNotEmpty;

    final callingBody = SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Focused header showing ONLY the active group name
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.embedded) ...[
                        IconButton.outlined(
                          tooltip: 'Change Group',
                          onPressed: _leaveGroup,
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        ),
                        const SizedBox(width: 10),
                      ],
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: catColor.withValues(alpha: 0.14),
                        child: Icon(
                          AppTheme.categoryIcon(activeCat.iconName),
                          color: catColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        activeCat.name,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            showCategoryDialog(context, existing: activeCat),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit Group'),
                      ),
                      if (queue.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _resetSession(queue: queue),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset'),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Prominent 1-click "Call Group at Once" card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: AppTheme.dangerRed.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.groups_rounded,
                              color: AppTheme.dangerRed, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Call ${activeCat.name} at Once',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (hasLink)
                            TextButton(
                              onPressed: () => showCategoryDialog(context,
                                  existing: activeCat),
                              child: const Text('Edit Link'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasLink
                            ? 'Opens your conference bridge & copies invite with all ${queue.length} number(s).'
                            : 'Add a conference room or SIP bridge link to call this group together in one click.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.dangerRed,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 13),
                            ),
                            onPressed: _callingInProgress
                                ? null
                                : () =>
                                    _startGroupCallAtOnce(activeCat, queue),
                            icon: Icon(
                              hasLink
                                  ? Icons.phone_in_talk_rounded
                                  : Icons.add_link_rounded,
                              size: 19,
                            ),
                            label: Text(
                              hasLink
                                  ? 'Call Group at Once'
                                  : 'Set Bridge & Enable',
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _callingInProgress || queue.isEmpty
                                ? null
                                : () => _sendGroupSms(activeCat, queue),
                            icon: const Icon(Icons.sms_outlined, size: 18),
                            label: const Text('Send Group SMS'),
                          ),
                          if (hasLink)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _copyConferenceInvite(activeCat, queue),
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: const Text('Copy Invite'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Note: Group SMS opens your Messages app with all group numbers pre-filled. '
                        'Simultaneous voice calls use your conference bridge link (mobile OS restricts merging cellular calls silently).',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (queue.isEmpty)
                EmptyStateCard(
                  icon: AppTheme.categoryIcon(activeCat.iconName),
                  title: 'No contacts in ${activeCat.name}',
                  subtitle:
                      'Add contacts or drag them into "${activeCat.name}" from the Contacts tab to build your call queue.',
                )
              else ...[
                // Progress strip
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Individual Call Queue',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '$handledCount / ${queue.length} handled  •  $completedCount connected',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            color: catColor,
                            backgroundColor: catColor.withValues(alpha: 0.14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (allHandled)
                  _buildSummaryCard(
                    context,
                    activeCat: activeCat,
                    queue: queue,
                    completedCount: completedCount,
                  )
                else if (currentContact != null)
                  _buildActiveContactCard(
                    context,
                    contact: currentContact,
                    index: safeIndex,
                    queue: queue,
                    categoryName: activeCat.name,
                    categoryColor: catColor,
                  ),
                const SizedBox(height: 16),
                // Drag-and-drop reorderable group queue
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Row(
                          children: [
                            Text(
                              'Call Order',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Spacer(),
                            Text(
                              'Drag handle to reorder',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: queue.length,
                        onReorder: (oldIndex, newIndex) => _onReorderQueue(
                          activeCat,
                          queue,
                          oldIndex,
                          newIndex,
                        ),
                        itemBuilder: (context, i) {
                          final contact = queue[i];
                          return _QueueRow(
                            key: ValueKey('group-member-${contact.id}'),
                            index: i,
                            position: i + 1,
                            contact: contact,
                            outcome: _outcomeFor(contact.id),
                            isActive: !allHandled && i == safeIndex,
                            onSelect: () => setState(() => _activeIndex = i),
                            onCall: () => _callContact(
                              contact,
                              activeCat.name,
                              queue,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (widget.embedded) return callingBody;
    return Scaffold(
      appBar: AppBar(
        title: Text(activeCat.name),
        actions: [
          if (queue.isNotEmpty)
            TextButton.icon(
              onPressed: () => _resetSession(queue: queue),
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset'),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: callingBody,
    );
  }

  Widget _buildGroupPicker(BuildContext context, AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Group Call',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap a group name to open its focused emergency call screen.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      final created = await showCategoryDialog(context);
                      if (created != null && mounted) {
                        _enterGroup(created.id);
                      }
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Group'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 620 ? 2 : 1;
                  final spacing = 12.0;
                  final width = cols == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth - spacing) / 2;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: state.categories.map((cat) {
                      final count = state.contacts
                          .where((c) => c.categoryId == cat.id)
                          .length;
                      final color = AppTheme.parseHex(cat.colorHex);
                      final hasLink =
                          (cat.conferenceLink ?? '').trim().isNotEmpty;
                      return SizedBox(
                        width: width,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _enterGroup(cat.id),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor:
                                        color.withValues(alpha: 0.14),
                                    child: Icon(
                                      AppTheme.categoryIcon(cat.iconName),
                                      color: color,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cat.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '$count contact(s)${hasLink ? ' • Bridge ready' : ''}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveContactCard(
    BuildContext context, {
    required Contact contact,
    required int index,
    required List<Contact> queue,
    required String categoryName,
    required Color categoryColor,
  }) {
    final outcome = _outcomeFor(contact.id);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: categoryColor, width: 1.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Contact ${index + 1} of ${queue.length}',
                    style: TextStyle(
                      color: categoryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (contact.favorite)
                  const Icon(Icons.star_rounded,
                      size: 18, color: Color(0xFFD97706)),
                const Spacer(),
                _OutcomeBadge(outcome: outcome),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              contact.name,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              contact.phoneNumber,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppTheme.primaryNavy,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              contact.relationship,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.callEmerald,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _callingInProgress
                    ? null
                    : () => _callContact(contact, categoryName, queue),
                icon: const Icon(Icons.call_rounded, size: 22),
                label: Text('Call ${contact.name}'),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (contact.altPhoneNumber != null &&
                    contact.altPhoneNumber!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: _callingInProgress
                        ? null
                        : () => _callContact(
                              contact,
                              categoryName,
                              queue,
                              useAlternativeNumber: true,
                            ),
                    icon: const Icon(Icons.phone_forwarded_outlined, size: 18),
                    label: Text('Call Alt (${contact.altPhoneNumber})'),
                  ),
                TextButton.icon(
                  onPressed: () => _markOutcome(
                    contact,
                    _MemberOutcome.skipped,
                    queue,
                    categoryName,
                  ),
                  icon: const Icon(Icons.skip_next_rounded, size: 18),
                  label: const Text('Skip to Next'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _markOutcome(
                    contact,
                    _MemberOutcome.completed,
                    queue,
                    categoryName,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded,
                      size: 17, color: AppTheme.callEmerald),
                  label: const Text('Connected / Done'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _markOutcome(
                    contact,
                    _MemberOutcome.noAnswer,
                    queue,
                    categoryName,
                  ),
                  icon: const Icon(Icons.phone_missed_rounded,
                      size: 17, color: AppTheme.warningAmber),
                  label: const Text('No Answer'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _markOutcome(
                    contact,
                    _MemberOutcome.failed,
                    queue,
                    categoryName,
                  ),
                  icon: const Icon(Icons.error_outline_rounded,
                      size: 17, color: AppTheme.dangerRed),
                  label: const Text('Failed'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required ContactCategory activeCat,
    required List<Contact> queue,
    required int completedCount,
  }) {
    final hasUnanswered = completedCount < queue.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.task_alt_rounded,
                    color: AppTheme.callEmerald, size: 28),
                const SizedBox(width: 10),
                Text(
                  'Group Session Complete',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'You went through all ${queue.length} contact(s) in ${activeCat.name}. '
              '$completedCount connected, ${queue.length - completedCount} unanswered, skipped, or failed.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (hasUnanswered)
                  FilledButton.icon(
                    onPressed: () =>
                        _resetSession(onlyUnanswered: true, queue: queue),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Retry Unanswered'),
                  ),
                OutlinedButton(
                  onPressed: () => _resetSession(queue: queue),
                  child: const Text('Restart All'),
                ),
                if (widget.embedded)
                  TextButton(
                    onPressed: _leaveGroup,
                    child: const Text('Change Group'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  final int index;
  final int position;
  final Contact contact;
  final _MemberOutcome outcome;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onCall;

  const _QueueRow({
    super.key,
    required this.index,
    required this.position,
    required this.contact,
    required this.outcome,
    required this.isActive,
    required this.onSelect,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppTheme.primaryNavy.withValues(alpha: 0.05)
          : Colors.transparent,
      child: ListTile(
        onTap: onSelect,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.drag_indicator_rounded, size: 20),
              ),
            ),
            CircleAvatar(
              radius: 15,
              backgroundColor: isActive
                  ? AppTheme.primaryNavy
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Text(
                '$position',
                style: TextStyle(
                  color: isActive ? Colors.white : null,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                contact.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (contact.favorite) ...[
              const SizedBox(width: 4),
              const Icon(Icons.star_rounded,
                  size: 16, color: Color(0xFFD97706)),
            ],
            const SizedBox(width: 8),
            _OutcomeBadge(outcome: outcome),
          ],
        ),
        subtitle: Text('${contact.phoneNumber}  •  ${contact.relationship}'),
        trailing: OutlinedButton.icon(
          onPressed: onCall,
          icon: const Icon(Icons.call_rounded,
              size: 16, color: AppTheme.callEmerald),
          label: const Text('Call'),
        ),
      ),
    );
  }
}

class _OutcomeBadge extends StatelessWidget {
  final _MemberOutcome outcome;

  const _OutcomeBadge({required this.outcome});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (outcome) {
      _MemberOutcome.pending => ('Pending', const Color(0xFF64748B)),
      _MemberOutcome.handedOff => ('Called', const Color(0xFF1D4ED8)),
      _MemberOutcome.completed => ('Connected', AppTheme.callEmerald),
      _MemberOutcome.noAnswer => ('No Answer', AppTheme.warningAmber),
      _MemberOutcome.failed => ('Failed', AppTheme.dangerRed),
      _MemberOutcome.skipped => ('Skipped', const Color(0xFF64748B)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
