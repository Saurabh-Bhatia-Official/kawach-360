import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/category_dialog.dart';
import '../widgets/common_widgets.dart';

/// Focused Group Emergency SMS screen.
///
/// - Picker view: clean list of group names (+ Add Group).
/// - Active group view: hides all other categories and shows ONLY the selected
///   group name, an editable message box defaulting to "Want help!", quick
///   message templates, a prominent "Send Group SMS" button, and a
///   drag-and-drop reorderable contact list with individual SMS buttons.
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

class _GroupCallScreenState extends State<GroupCallScreen> {
  static const List<String> _templates = [
    'Want help!',
    'Call me back urgently.',
    'Need medical help immediately.',
    'I am safe now.',
  ];

  int? _selectedCategoryId;
  bool _sending = false;
  late final TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    final defaultMsg = context.read<AppState>().defaultEmergencyMessage;
    _messageController = TextEditingController(text: defaultMsg);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _enterGroup(int categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
    });
  }

  void _leaveGroup() {
    setState(() {
      _selectedCategoryId = null;
    });
  }

  Future<void> _sendGroupSms(
    ContactCategory category,
    List<Contact> members,
  ) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final message = _messageController.text.trim().isEmpty
        ? state.defaultEmergencyMessage
        : _messageController.text.trim();

    setState(() => _sending = true);
    try {
      final outcome = await state.sendGroupSms(
        category,
        members,
        customMessage: message,
      );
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
          content: Text('Could not send group SMS: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _copyMessage() async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final text = _messageController.text.trim().isEmpty
        ? state.defaultEmergencyMessage
        : _messageController.text.trim();
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Message copied to clipboard.'),
      ),
    );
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

    if (!hasValidSelection) {
      final pickerBody = _buildGroupPicker(context, state);
      if (widget.embedded) return pickerBody;
      return Scaffold(
        appBar: AppBar(title: const Text('Group Alert')),
        body: pickerBody,
      );
    }

    // Active group view: show ONLY the selected group name (other categories hidden!)
    final activeCat =
        state.categories.firstWhere((c) => c.id == _selectedCategoryId);
    final members = state.filterContacts(categoryId: activeCat.id);
    final catColor = AppTheme.parseHex(activeCat.colorHex);

    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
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
                  TextButton.icon(
                    onPressed: () =>
                        showCategoryDialog(context, existing: activeCat),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit Group'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Customizable Emergency Group Message Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: AppTheme.dangerRed.withValues(alpha: 0.35),
                    width: 1.4,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sms_rounded,
                              color: AppTheme.dangerRed, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Emergency Group Message',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            '${members.length} recipient(s)',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _messageController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Message (customize anytime)',
                          hintText: 'Want help!',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _templates
                            .map((tpl) => ActionChip(
                                  label: Text(tpl),
                                  onPressed: () {
                                    setState(() {
                                      _messageController.text = tpl;
                                      _messageController.selection =
                                          TextSelection.collapsed(
                                              offset: tpl.length);
                                    });
                                  },
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.dangerRed,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: _sending || members.isEmpty
                              ? null
                              : () => _sendGroupSms(activeCat, members),
                          icon: const Icon(Icons.send_rounded, size: 20),
                          label: Text(
                            members.isEmpty
                                ? 'Send Group SMS'
                                : 'Send Group SMS (${members.length})',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _copyMessage,
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: const Text('Copy Message'),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final msg = _messageController.text.trim().isEmpty
                                  ? 'Want help!'
                                  : _messageController.text.trim();
                              await state
                                  .updateSettings({'sms.default_message': msg});
                              messenger.showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text('Saved as default message.'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.bookmark_add_outlined,
                                size: 17),
                            label: const Text('Save as Default'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (members.isEmpty)
                EmptyStateCard(
                  icon: AppTheme.categoryIcon(activeCat.iconName),
                  title: 'No contacts in ${activeCat.name}',
                  subtitle:
                      'Add contacts or drag them into "${activeCat.name}" from the Contacts tab.',
                )
              else
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Row(
                          children: [
                            Text(
                              'Group Contacts',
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
                        itemCount: members.length,
                        onReorder: (oldIndex, newIndex) => _onReorderQueue(
                          activeCat,
                          members,
                          oldIndex,
                          newIndex,
                        ),
                        itemBuilder: (context, i) {
                          final contact = members[i];
                          return Material(
                            key: ValueKey('group-member-${contact.id}'),
                            color: Colors.transparent,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              leading: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ReorderableDragStartListener(
                                    index: i,
                                    child: const Padding(
                                      padding: EdgeInsets.only(right: 6),
                                      child: Icon(Icons.drag_indicator_rounded,
                                          size: 20),
                                    ),
                                  ),
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor:
                                        catColor.withValues(alpha: 0.14),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        color: catColor,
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
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (contact.favorite) ...[
                                    const SizedBox(width: 4),
                                    const Icon(Icons.star_rounded,
                                        size: 16, color: Color(0xFFD97706)),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                '${contact.phoneNumber}  •  ${contact.relationship}',
                              ),
                              trailing: OutlinedButton.icon(
                                onPressed: () => triggerSingleSms(
                                  context,
                                  contact,
                                  customMessage: _messageController.text,
                                ),
                                icon: const Icon(Icons.sms_outlined,
                                    size: 16, color: AppTheme.callEmerald),
                                label: const Text('SMS'),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(activeCat.name)),
      body: body,
    );
  }

  Widget _buildGroupPicker(BuildContext context, AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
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
                        'Group Alert',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Select a group to customize and send an emergency SMS alert.',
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
                                          '$count contact(s)',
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
}
