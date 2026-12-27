import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onAddContact;
  final VoidCallback onViewContacts;
  final VoidCallback onViewHistory;
  final VoidCallback onOpenSettings;
  final void Function(Contact contact) onOpenContact;
  final void Function({int? categoryId}) onStartGroupCall;

  const DashboardScreen({
    super.key,
    required this.onAddContact,
    required this.onViewContacts,
    required this.onViewHistory,
    required this.onOpenSettings,
    required this.onOpenContact,
    required this.onStartGroupCall,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _quickQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final summary = state.dashboard;
    final quickMatches = _quickQuery.trim().isEmpty
        ? const <Contact>[]
        : state.filterContacts(query: _quickQuery).take(5).toList();
    final dateFmt = DateFormat('MMM d, h:mm a');

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BackendStatusBanner(
                  online: state.backendOnline,
                  databaseMode: state.databaseMode,
                  onOpenSettings: widget.onOpenSettings,
                ),
                // Header & quick search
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
                          'Kawach 360',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Quick emergency access — one tap to call any saved contact or group.',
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
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.dangerRed,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => widget.onStartGroupCall(),
                          icon: const Icon(Icons.phone_in_talk_rounded,
                              size: 18),
                          label: const Text('Emergency Group Call'),
                        ),
                        OutlinedButton.icon(
                          onPressed: widget.onAddContact,
                          icon: const Icon(Icons.person_add_alt_1_rounded,
                              size: 18),
                          label: const Text('Add Contact'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Quick search bar
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _quickQuery = v),
                  decoration: InputDecoration(
                    hintText:
                        'Quick search by name, phone number, category, or relationship...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _quickQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _quickQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
                if (_quickQuery.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: quickMatches.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(18),
                            child: Text('No saved contacts match your search.'),
                          )
                        : Column(
                            children: [
                              for (int i = 0; i < quickMatches.length; i++) ...[
                                ContactQuickTile(
                                  contact: quickMatches[i],
                                  onTap: () =>
                                      widget.onOpenContact(quickMatches[i]),
                                  onCall: () => triggerSingleCall(
                                      context, quickMatches[i]),
                                ),
                                if (i < quickMatches.length - 1)
                                  const Divider(height: 1),
                              ],
                            ],
                          ),
                  ),
                ],
                const SizedBox(height: 20),
                // Metric summary cards
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 700 ? 3 : 1;
                    final width = cols == 1
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 28) / 3;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        SizedBox(
                          width: width,
                          child: _StatCard(
                            label: 'Total Saved Contacts',
                            value: '${summary?.totalContacts ?? 0}',
                            icon: Icons.contacts_rounded,
                            color: AppTheme.primaryNavy,
                            onTap: widget.onViewContacts,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _StatCard(
                            label: 'Contact Categories',
                            value: '${summary?.totalCategories ?? state.categories.length}',
                            icon: Icons.category_rounded,
                            color: const Color(0xFF1D4ED8),
                            onTap: widget.onViewContacts,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _StatCard(
                            label: 'Logged Call Attempts',
                            value: '${summary?.totalCalls ?? 0}',
                            icon: Icons.history_rounded,
                            color: AppTheme.callEmerald,
                            onTap: widget.onViewHistory,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                // Category summary
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Emergency Group Call by Category',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            TextButton.icon(
                              onPressed: () => widget.onStartGroupCall(),
                              icon: const Icon(Icons.phone_in_talk_rounded,
                                  size: 16),
                              label: const Text('Open'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (summary == null || summary.categorySummary.isEmpty)
                          Text(
                            'Categories appear here once you manually add contacts. Tap any category to launch a step-by-step group call session.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          )
                        else
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: summary.categorySummary
                                .map((item) => ActionChip(
                                      avatar: Icon(
                                        AppTheme.categoryIcon(item.iconName),
                                        size: 16,
                                        color:
                                            AppTheme.parseHex(item.colorHex),
                                      ),
                                      label: Text(
                                          '${item.categoryName} (${item.count}) • Call Group'),
                                      onPressed: () => widget.onStartGroupCall(
                                          categoryId: item.categoryId),
                                    ))
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Recent added + Recent called
                if (state.favoriteContacts.isNotEmpty) ...[
                  _buildFavoritesCard(context, state.favoriteContacts),
                  const SizedBox(height: 20),
                ],
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = constraints.maxWidth >= 860;
                    final recentAddedCard = _buildRecentAdded(context, summary);
                    final recentCalledCard =
                        _buildRecentCalled(context, summary, dateFmt);

                    if (sideBySide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: recentAddedCard),
                          const SizedBox(width: 16),
                          Expanded(child: recentCalledCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        recentAddedCard,
                        const SizedBox(height: 16),
                        recentCalledCard,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFavoritesCard(BuildContext context, List<Contact> favorites) {
    final shown = favorites.take(5).toList();
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 20, color: Color(0xFFD97706)),
                    const SizedBox(width: 6),
                    Text(
                      'Favorite Contacts',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: widget.onViewContacts,
                  child: const Text('All'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (int i = 0; i < shown.length; i++) ...[
            ContactQuickTile(
              contact: shown[i],
              onTap: () => widget.onOpenContact(shown[i]),
              onCall: () => triggerSingleCall(context, shown[i]),
            ),
            if (i < shown.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentAdded(BuildContext context, DashboardSummary? summary) {
    final items = summary?.recentlyAddedContacts ?? const [];
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recently Added',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: widget.onViewContacts,
                  child: const Text('View all'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No contacts added yet. Click "Add Contact" to start.'),
            )
          else
            for (int i = 0; i < items.length; i++) ...[
              ContactQuickTile(
                contact: items[i],
                onTap: () => widget.onOpenContact(items[i]),
                onCall: () => triggerSingleCall(context, items[i]),
              ),
              if (i < items.length - 1) const Divider(height: 1),
            ],
        ],
      ),
    );
  }

  Widget _buildRecentCalled(
    BuildContext context,
    DashboardSummary? summary,
    DateFormat dateFmt,
  ) {
    final items = summary?.recentlyCalledContacts ?? const [];
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recently Called',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: widget.onViewHistory,
                  child: const Text('History'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No call attempts logged yet.'),
            )
          else
            for (int i = 0; i < items.length; i++) ...[
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.statusColor(items[i].callStatus)
                      .withValues(alpha: 0.12),
                  child: Icon(
                    Icons.call_made_rounded,
                    size: 18,
                    color: AppTheme.statusColor(items[i].callStatus),
                  ),
                ),
                title: Text(
                  items[i].contactName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${items[i].phoneNumber}  •  ${dateFmt.format(items[i].calledAt.toLocal())}',
                ),
                trailing: StatusBadge(status: items[i].callStatus),
              ),
              if (i < items.length - 1) const Divider(height: 1),
            ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
