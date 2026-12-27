import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/common_widgets.dart';

class CallHistoryScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const CallHistoryScreen({super.key, required this.onOpenSettings});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final dateFmt = DateFormat('MMM d, yyyy • h:mm a');
    final q = _query.trim().toLowerCase();
    final entries = state.callHistory.where((h) {
      if (q.isEmpty) return true;
      return h.contactName.toLowerCase().contains(q) ||
          h.phoneNumber.toLowerCase().contains(q) ||
          h.platform.toLowerCase().contains(q) ||
          h.callStatus.toLowerCase().contains(q) ||
          (h.notes ?? '').toLowerCase().contains(q);
    }).toList();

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
                      Text(
                        'Call History',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Locally stored calling attempts. "HANDED OFF" means the dialer opened — completion is only recorded when confirmed.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText:
                              'Search history by contact name, phone, platform, or status...',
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
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              if (entries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: EmptyStateCard(
                      icon: Icons.history_rounded,
                      title: state.callHistory.isEmpty
                          ? 'No call history yet'
                          : 'No matching history entries',
                      subtitle:
                          'When you press Call on an individual contact, the attempt is logged locally with the calling platform and status.',
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final entry = entries[i];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor:
                                AppTheme.statusColor(entry.callStatus)
                                    .withValues(alpha: 0.12),
                            child: Icon(
                              Icons.call_made_rounded,
                              color: AppTheme.statusColor(entry.callStatus),
                              size: 20,
                            ),
                          ),
                          title: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                entry.contactName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              StatusBadge(status: entry.callStatus),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${entry.phoneNumber}  •  ${dateFmt.format(entry.calledAt.toLocal())}',
                              ),
                              Text(
                                '${entry.platform}  •  ${AppTheme.formatMethodLabel(entry.callingMethod)}'
                                '${entry.notes != null && entry.notes!.isNotEmpty ? '  •  ${entry.notes}' : ''}',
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
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              if (action == 'delete') {
                                final ok = await confirmDeleteDialog(
                                  context,
                                  title: 'Delete Call Entry',
                                  message:
                                      'Remove this call history entry for ${entry.contactName}?',
                                );
                                if (ok) {
                                  await state.deleteCallHistoryEntry(entry.id);
                                }
                              } else {
                                await state.updateCallStatus(entry.id, action);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'COMPLETED',
                                  child: Text('Mark Completed')),
                              PopupMenuItem(
                                  value: 'CANCELLED',
                                  child: Text('Mark Cancelled')),
                              PopupMenuItem(
                                  value: 'FAILED',
                                  child: Text('Mark Failed')),
                              PopupMenuDivider(),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete entry',
                                    style:
                                        TextStyle(color: AppTheme.dangerRed)),
                              ),
                            ],
                          ),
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
