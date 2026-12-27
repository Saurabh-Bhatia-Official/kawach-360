import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/category_dialog.dart';
import '../widgets/common_widgets.dart';

class ContactsScreen extends StatefulWidget {
  final VoidCallback onAddContact;
  final void Function(Contact contact) onOpenContact;
  final void Function(Contact contact) onEditContact;
  final VoidCallback onOpenSettings;
  final void Function({int? categoryId}) onStartGroupCall;

  const ContactsScreen({
    super.key,
    required this.onAddContact,
    required this.onOpenContact,
    required this.onEditContact,
    required this.onOpenSettings,
    required this.onStartGroupCall,
  });

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  String _query = '';
  int? _selectedCategoryId;
  bool _favoritesOnly = false;
  bool _isDraggingContact = false;
  ContactSortOrder _sortOrder = ContactSortOrder.alphabetical;
  final _searchController = TextEditingController();

  Future<void> _moveContactToGroup(Contact contact, ContactCategory target) async {
    if (contact.categoryId == target.id) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context
          .read<AppState>()
          .moveContactToCategory(contact.id, target.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.callEmerald,
          content: Text('Moved ${contact.name} to ${target.name}.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Could not move contact: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteContact(Contact contact) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Contact',
      message:
          'Are you sure you want to delete "${contact.name}"? Past call history entries will be preserved.',
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AppState>().deleteContact(contact.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Deleted ${contact.name}.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Failed to delete contact: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filtered = state.filterContacts(
      query: _query,
      categoryId: _selectedCategoryId,
      favoritesOnly: _favoritesOnly,
      sortOrder: _sortOrder,
    );

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BackendStatusBanner(
                        online: state.backendOnline,
                        databaseMode: state.databaseMode,
                        onOpenSettings: widget.onOpenSettings,
                      ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Contacts',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${filtered.length} shown • instant offline search & individual calling',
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
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.dangerRed,
                                  side: const BorderSide(
                                      color: AppTheme.dangerRed),
                                ),
                                onPressed: () => widget.onStartGroupCall(
                                    categoryId: _selectedCategoryId),
                                icon: const Icon(Icons.campaign_outlined,
                                    size: 18),
                                label: Text(_selectedCategoryId == null
                                    ? 'Group Call'
                                    : 'Call Category'),
                              ),
                              FilledButton.icon(
                                onPressed: widget.onAddContact,
                                icon: const Icon(Icons.person_add_alt_1_rounded,
                                    size: 18),
                                label: const Text('Add Contact'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: InputDecoration(
                                hintText:
                                    'Search name, phone, relationship, address, or notes...',
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<ContactSortOrder>(
                            tooltip: 'Sort contacts',
                            initialValue: _sortOrder,
                            onSelected: (order) =>
                                setState(() => _sortOrder = order),
                            icon: const Icon(Icons.sort_rounded),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: ContactSortOrder.alphabetical,
                                child: Text('Sort A–Z (Favorites first)'),
                              ),
                              PopupMenuItem(
                                value: ContactSortOrder.recentlyAdded,
                                child: Text('Sort Recently Added'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Category / Relationship drop-zone filter chips (drag any contact here)
                      if (_isDraggingContact) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.move_down_rounded,
                                  size: 16, color: AppTheme.primaryNavy),
                              const SizedBox(width: 6),
                              Text(
                                'Drop contact onto a relationship category below to move it:',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: AppTheme.primaryNavy,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('All'),
                              selected: _selectedCategoryId == null &&
                                  !_favoritesOnly,
                              onSelected: (_) => setState(() {
                                _selectedCategoryId = null;
                                _favoritesOnly = false;
                              }),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              avatar: const Icon(Icons.star_rounded,
                                  size: 16, color: Color(0xFFD97706)),
                              label: const Text('Favorites'),
                              selected: _favoritesOnly,
                              onSelected: (v) =>
                                  setState(() => _favoritesOnly = v),
                            ),
                            for (final cat in state.categories) ...[
                              const SizedBox(width: 8),
                              DragTarget<Contact>(
                                onWillAcceptWithDetails: (details) =>
                                    details.data.categoryId != cat.id,
                                onAcceptWithDetails: (details) =>
                                    _moveContactToGroup(details.data, cat),
                                builder: (context, candidates, _) {
                                  final isHovered = candidates.isNotEmpty;
                                  final catColor =
                                      AppTheme.parseHex(cat.colorHex);
                                  return AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 120),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: isHovered
                                          ? Border.all(
                                              color: catColor, width: 2.2)
                                          : (_isDraggingContact
                                              ? Border.all(
                                                  color: catColor.withValues(
                                                      alpha: 0.45),
                                                  width: 1.2)
                                              : null),
                                    ),
                                    child: FilterChip(
                                      backgroundColor: isHovered
                                          ? catColor.withValues(alpha: 0.16)
                                          : null,
                                      label: Text(cat.name),
                                      selected: _selectedCategoryId == cat.id,
                                      onSelected: (selected) => setState(() {
                                        _selectedCategoryId =
                                            selected ? cat.id : null;
                                      }),
                                    ),
                                  );
                                },
                              ),
                            ],
                            const SizedBox(width: 8),
                            ActionChip(
                              avatar: const Icon(Icons.add_rounded, size: 16),
                              label: const Text('Add Group'),
                              onPressed: () async {
                                final created =
                                    await showCategoryDialog(context);
                                if (created != null && mounted) {
                                  setState(
                                      () => _selectedCategoryId = created.id);
                                }
                              },
                            ),
                            if (_selectedCategoryId != null) ...[
                              const SizedBox(width: 6),
                              ActionChip(
                                avatar:
                                    const Icon(Icons.edit_outlined, size: 15),
                                label: const Text('Edit Group'),
                                onPressed: () {
                                  final cat = state.categories.firstWhere(
                                    (c) => c.id == _selectedCategoryId,
                                  );
                                  showCategoryDialog(context, existing: cat);
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (state.contacts.isNotEmpty && !_isDraggingContact)
                        Text(
                          'Tip: Drag the ⋮⋮ handle on any contact onto a category pill above to move it.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: EmptyStateCard(
                      icon: Icons.contact_phone_outlined,
                      title: state.contacts.isEmpty
                          ? 'No emergency contacts saved yet'
                          : 'No matching contacts found',
                      subtitle: state.contacts.isEmpty
                          ? 'Manually add trusted family, medical, police, fire, or utility numbers so you can call them individually whenever needed.'
                          : 'Try clearing your search term or selecting a different category filter.',
                      actionLabel:
                          state.contacts.isEmpty ? 'Add First Contact' : null,
                      onAction:
                          state.contacts.isEmpty ? widget.onAddContact : null,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.crossAxisExtent >= 960
                          ? 3
                          : constraints.crossAxisExtent >= 620
                              ? 2
                              : 1;
                      if (cols == 1) {
                        return SliverList.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => _ContactCard(
                            contact: filtered[i],
                            compact: state.compactCards,
                            onTap: () => widget.onOpenContact(filtered[i]),
                            onEdit: () => widget.onEditContact(filtered[i]),
                            onDelete: () => _deleteContact(filtered[i]),
                            onCall: () =>
                                triggerSingleCall(context, filtered[i]),
                            onDragStateChanged: (dragging) =>
                                setState(() => _isDraggingContact = dragging),
                          ),
                        );
                      }
                      return SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: state.compactCards ? 204 : 258,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) => _ContactCard(
                          contact: filtered[i],
                          compact: state.compactCards,
                          onTap: () => widget.onOpenContact(filtered[i]),
                          onEdit: () => widget.onEditContact(filtered[i]),
                          onDelete: () => _deleteContact(filtered[i]),
                          onCall: () => triggerSingleCall(context, filtered[i]),
                          onDragStateChanged: (dragging) =>
                              setState(() => _isDraggingContact = dragging),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final Contact contact;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCall;
  final void Function(bool dragging)? onDragStateChanged;

  const _ContactCard({
    required this.contact,
    required this.compact,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onCall,
    this.onDragStateChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.parseHex(contact.categoryColorHex);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: compact ? 18 : 22,
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Icon(
                      AppTheme.categoryIcon(contact.categoryIconName),
                      color: color,
                      size: compact ? 18 : 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                contact.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: compact ? 15 : 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (contact.favorite)
                              const Icon(Icons.star_rounded,
                                  size: 18, color: Color(0xFFD97706)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          contact.relationship,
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
                  Draggable<Contact>(
                    data: contact,
                    onDragStarted: () => onDragStateChanged?.call(true),
                    onDragEnd: (_) => onDragStateChanged?.call(false),
                    onDraggableCanceled: (_, __) =>
                        onDragStateChanged?.call(false),
                    feedback: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.drag_indicator_rounded,
                                size: 18, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(
                              '${contact.name} (${contact.relationship})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: Tooltip(
                      message: 'Drag to a category above to reassign',
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4, top: 8),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'view') onTap();
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'view', child: Text('View details')),
                      PopupMenuItem(value: 'edit', child: Text('Edit contact')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete',
                            style: TextStyle(color: AppTheme.dangerRed)),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: compact ? 8 : 12),
              CategoryBadge(
                name: contact.categoryName,
                colorHex: contact.categoryColorHex,
                iconName: contact.categoryIconName,
                compact: compact,
              ),
              SizedBox(height: compact ? 8 : 12),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      contact.phoneNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (!compact &&
                  contact.altPhoneNumber != null &&
                  contact.altPhoneNumber!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.phone_forwarded_outlined,
                        size: 15,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        contact.altPhoneNumber!,
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              SizedBox(height: compact ? 10 : 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.callEmerald,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                            vertical: compact ? 8 : 10, horizontal: 12),
                      ),
                      onPressed: onCall,
                      icon: const Icon(Icons.call_rounded, size: 17),
                      label: const Text('Call'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'View Details',
                    onPressed: onTap,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
