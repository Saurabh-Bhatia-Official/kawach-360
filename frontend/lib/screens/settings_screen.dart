import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/category_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiUrlController;
  late TextEditingController _apiKeyController;
  late TextEditingController _sipPrefixController;
  bool _testing = false;
  String? _connectionFeedback;
  bool _connectionOk = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _apiUrlController = TextEditingController(text: state.apiBaseUrl);
    _apiKeyController = TextEditingController(text: state.api.apiKey);
    _sipPrefixController =
        TextEditingController(text: state.settings['calling.sip_prefix'] ?? 'sip:');
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    _apiKeyController.dispose();
    _sipPrefixController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _connectionFeedback = null;
    });
    final health = await context
        .read<AppState>()
        .configureAndTestConnection(_apiUrlController.text, _apiKeyController.text);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _connectionOk = health.online;
      _connectionFeedback = health.online
          ? 'Connected (database mode: ${health.databaseMode}, v${health.version})'
          : 'Unreachable — verify Spring Boot is running on this address.';
    });
  }

  Future<void> _showExportDialog() async {
    final state = context.read<AppState>();
    try {
      final jsonText = await state.exportBackupJson(includeCallHistory: true);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Export JSON Backup'),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Copy and save this JSON backup in a safe local location.',
                ),
                const SizedBox(height: 10),
                Container(
                  constraints: const BoxConstraints(maxHeight: 280),
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      jsonText,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: jsonText));
                if (ctx.mounted) Navigator.of(ctx).pop();
                messenger.showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Backup JSON copied to clipboard.'),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy JSON'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Export failed: $e'),
        ),
      );
    }
  }

  Future<void> _showRestoreDialog() async {
    final controller = TextEditingController();
    bool replaceExisting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Restore from JSON Backup'),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: const InputDecoration(
                    hintText: 'Paste exported Kawach 360 backup JSON here...',
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: replaceExisting,
                  onChanged: (v) => setLocal(() => replaceExisting = v ?? false),
                  title: const Text('Replace existing contacts'),
                  subtitle: const Text(
                    'When unchecked, new contacts are merged without deleting existing ones.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final result = await context.read<AppState>().restoreBackupJson(
                        controller.text,
                        replaceExisting: replaceExisting,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  messenger.showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppTheme.callEmerald,
                      content: Text(
                        'Restored ${result.contactsRestored} contact(s), skipped ${result.contactsSkipped} (${result.mode}).',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppTheme.dangerRed,
                      content: Text('Restore failed: $e'),
                    ),
                  );
                }
              },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _showAddCategoryDialog() => showCategoryDialog(context);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = state.settings;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              // Localhost & Database Configuration
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.dns_outlined,
                        title: 'Localhost Backend & Database',
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: state.backendSyncEnabled,
                        onChanged: (v) => state.setBackendSyncEnabled(v),
                        title: const Text('Enable Optional Backend Sync'),
                        subtitle: const Text(
                          'OFF by default (standalone offline-first mode). Data always stays in your local database.',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _apiUrlController,
                        decoration: const InputDecoration(
                          labelText: 'Backend API Base URL',
                          helperText:
                              'Default: http://localhost:8080/api/v1. On mobile devices, use your computer\'s LAN IP.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _apiKeyController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Optional API Key (X-API-Key)',
                          helperText:
                              'Only required if ECMS_ENFORCE_API_KEY=true on the backend.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: _testing ? null : _testConnection,
                            icon: _testing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('Save & Test Connection'),
                          ),
                          Chip(
                            avatar: Icon(
                              Icons.storage_rounded,
                              size: 16,
                              color: state.backendOnline
                                  ? AppTheme.callEmerald
                                  : AppTheme.primaryNavy,
                            ),
                            label: Text(
                              state.backendOnline
                                  ? 'Synced (${state.databaseMode})'
                                  : 'Stored in Local Database',
                            ),
                          ),
                        ],
                      ),
                      if (_connectionFeedback != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _connectionFeedback!,
                          style: TextStyle(
                            color: _connectionOk
                                ? AppTheme.callEmerald
                                : AppTheme.warningAmber,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Calling Method Configuration
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.call_outlined,
                        title: 'Calling Method Configuration',
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue:
                            settings['calling.mobile_method'] ?? 'NATIVE_DIALER',
                        decoration:
                            const InputDecoration(labelText: 'Mobile (Android / iOS)'),
                        items: const [
                          DropdownMenuItem(
                              value: 'NATIVE_DIALER',
                              child: Text('Native Phone Dialer (recommended)')),
                          DropdownMenuItem(
                              value: 'TEL_LINK', child: Text('Telephone Link (tel:)')),
                          DropdownMenuItem(
                              value: 'SIP_URI', child: Text('SIP / VoIP URI')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            state.updateSettings({'calling.mobile_method': v});
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            settings['calling.desktop_method'] ?? 'TEL_LINK',
                        decoration: const InputDecoration(
                            labelText: 'Desktop (Windows / macOS / Linux)'),
                        items: const [
                          DropdownMenuItem(
                              value: 'TEL_LINK',
                              child: Text('OS Default Calling App (tel:)')),
                          DropdownMenuItem(
                              value: 'SIP_URI',
                              child: Text('SIP / VoIP Client (sip:)')),
                          DropdownMenuItem(
                              value: 'VOIP_APP', child: Text('VoIP App Handoff')),
                          DropdownMenuItem(
                              value: 'MANUAL_COPY',
                              child: Text('Copy Number Only')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            state.updateSettings({'calling.desktop_method': v});
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            settings['calling.web_method'] ?? 'TEL_LINK',
                        decoration:
                            const InputDecoration(labelText: 'Web Browser'),
                        items: const [
                          DropdownMenuItem(
                              value: 'TEL_LINK',
                              child: Text('Telephone Link (tel:)')),
                          DropdownMenuItem(
                              value: 'SIP_URI', child: Text('SIP / VoIP URI')),
                          DropdownMenuItem(
                              value: 'MANUAL_COPY',
                              child: Text('Copy Number Only')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            state.updateSettings({'calling.web_method': v});
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _sipPrefixController,
                              decoration: const InputDecoration(
                                labelText: 'SIP URI Prefix',
                                hintText: 'sip:',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () {
                              state.updateSettings({
                                'calling.sip_prefix':
                                    _sipPrefixController.text.trim().isEmpty
                                        ? 'sip:'
                                        : _sipPrefixController.text.trim(),
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('SIP prefix updated.')),
                              );
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: state.confirmBeforeCall,
                        onChanged: (v) => state.updateSettings(
                            {'calling.confirm_before_call': '$v'}),
                        title: const Text('Confirm before placing each call'),
                        subtitle: const Text(
                          'Recommended to prevent accidental individual calls.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Preferences & Optional Login
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.tune_rounded,
                        title: 'Application Preferences & Security',
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: settings['ui.default_theme'] ?? 'light',
                        decoration: const InputDecoration(labelText: 'Theme'),
                        items: const [
                          DropdownMenuItem(value: 'light', child: Text('Light')),
                          DropdownMenuItem(value: 'dark', child: Text('Dark')),
                          DropdownMenuItem(
                              value: 'system', child: Text('Follow System')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            state.updateSettings({'ui.default_theme': v});
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: state.compactCards,
                        onChanged: (v) =>
                            state.updateSettings({'ui.compact_cards': '$v'}),
                        title: const Text('Compact contact cards'),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: state.loginEnabled,
                        onChanged: (v) => state
                            .updateSettings({'security.login_enabled': '$v'}),
                        title: const Text('Optional local passcode gate'),
                        subtitle: const Text(
                            'Default demo PIN is 1234. Lock anytime from this screen.'),
                      ),
                      if (state.loginEnabled)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: state.lockApp,
                            icon: const Icon(Icons.lock_outline_rounded, size: 18),
                            label: const Text('Lock Now'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Categories manager
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _SectionHeader(
                            icon: Icons.category_outlined,
                            title: 'Contact Categories',
                          ),
                          OutlinedButton.icon(
                            onPressed: _showAddCategoryDialog,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: state.categories
                            .map((cat) => InputChip(
                                  avatar: Icon(
                                    AppTheme.categoryIcon(cat.iconName),
                                    size: 16,
                                    color: AppTheme.parseHex(cat.colorHex),
                                  ),
                                  label: Text(
                                      '${cat.name} (${cat.contactCount})'),
                                  tooltip: 'Tap to edit group name',
                                  onPressed: () => showCategoryDialog(
                                    context,
                                    existing: cat,
                                  ),
                                  onDeleted: cat.system
                                      ? null
                                      : () async {
                                          final ok = await confirmDeleteDialog(
                                            context,
                                            title: 'Delete Category',
                                            message:
                                                'Delete custom category "${cat.name}"?',
                                          );
                                          if (!ok) return;
                                          try {
                                            await state.deleteCategory(cat.id);
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text('$e')),
                                            );
                                          }
                                        },
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap any category / group above to rename it, edit its description, or change its color.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Backup & Restore
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.backup_outlined,
                        title: 'Data Backup & Restore',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Export your manually saved contacts, categories, settings, and call history as portable JSON, or restore from an earlier backup.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _showExportDialog,
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Export JSON Backup'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _showRestoreDialog,
                            icon: const Icon(Icons.upload_rounded, size: 18),
                            label: const Text('Restore from JSON'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.dangerRed,
                              side: const BorderSide(color: AppTheme.dangerRed),
                            ),
                            onPressed: () async {
                              final confirmed = await confirmDeleteDialog(
                                context,
                                title: 'Clear All Application Data',
                                message:
                                    'This permanently removes all saved contacts, custom categories, call history, and resets preferences on this device. Export a JSON backup first if needed.',
                              );
                              if (!confirmed || !context.mounted) return;
                              final messenger = ScaffoldMessenger.of(context);
                              await state.clearAllLocalData();
                              messenger.showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(
                                      'Local database cleared and reset to defaults.'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.delete_forever_outlined,
                                size: 18),
                            label: const Text('Clear Application Data'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Performance Diagnostics (PRD v2.0)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.speed_rounded,
                        title: 'Performance Diagnostics',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _DiagChip(
                            label: 'Mode',
                            value: state.backendSyncEnabled
                                ? 'Optional Sync'
                                : 'Standalone Offline',
                          ),
                          _DiagChip(
                            label: 'Startup',
                            value: '${state.startupMs} ms',
                          ),
                          _DiagChip(
                            label: 'Local Load',
                            value: '${state.localLoadMs} ms',
                          ),
                          _DiagChip(
                            label: 'Last Search',
                            value:
                                '${state.lastSearchMs.toStringAsFixed(2)} ms',
                          ),
                          _DiagChip(
                            label: 'Local DB Size',
                            value:
                                '${(state.localStorageBytes / 1024).toStringAsFixed(1)} KB',
                          ),
                          _DiagChip(
                            label: 'Records',
                            value:
                                '${state.contacts.length} contacts · ${state.callHistory.length} calls',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Application Information
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.info_outline_rounded,
                        title: 'Application Information',
                      ),
                      const SizedBox(height: 10),
                      const Text(
                          'Kawach 360 — Emergency Contact Management System v2.0.0'),
                      const SizedBox(height: 4),
                      Text(
                        'Standalone localhost application. Automatic calling, bulk calling, and automatic emergency number detection are strictly out of scope by design.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagChip extends StatelessWidget {
  final String label;
  final String value;

  const _DiagChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
