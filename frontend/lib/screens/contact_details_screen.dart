import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/call_action_helper.dart';
import '../widgets/common_widgets.dart';
import 'contact_form_screen.dart';

class ContactDetailsScreen extends StatelessWidget {
  final int contactId;

  const ContactDetailsScreen({super.key, required this.contactId});

  Future<void> _copyNumber(BuildContext context, String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Copied $number to clipboard.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final contact = state.findContactById(contactId);

    if (contact == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contact Details')),
        body: const Center(child: Text('This contact is no longer available.')),
      );
    }

    final history = state.historyForContact(contact.id);
    final color = AppTheme.parseHex(contact.categoryColorHex);
    final dateFmt = DateFormat('MMM d, yyyy • h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Details'),
        actions: [
          IconButton(
            tooltip: 'Edit Contact',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<Contact>(
                  builder: (_) => ContactFormScreen(existing: contact),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Delete Contact',
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppTheme.dangerRed),
            onPressed: () async {
              final confirmed = await confirmDeleteDialog(
                context,
                title: 'Delete Contact',
                message:
                    'Delete "${contact.name}"? Past call history entries will remain.',
              );
              if (!confirmed || !context.mounted) return;
              await state.deleteContact(contact.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: color.withValues(alpha: 0.14),
                              child: Icon(
                                AppTheme.categoryIcon(contact.categoryIconName),
                                color: color,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          contact.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                      if (contact.favorite) ...[
                                        const SizedBox(width: 6),
                                        const Icon(Icons.star_rounded,
                                            color: Color(0xFFD97706)),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    contact.relationship,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  CategoryBadge(
                                    name: contact.categoryName,
                                    colorHex: contact.categoryColorHex,
                                    iconName: contact.categoryIconName,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Divider(height: 1),
                        const SizedBox(height: 18),
                        _PhoneRow(
                          label: 'Primary Phone Number',
                          number: contact.phoneNumber,
                          onCall: () => triggerSingleCall(context, contact),
                          onCopy: () =>
                              _copyNumber(context, contact.phoneNumber),
                        ),
                        if (contact.altPhoneNumber != null &&
                            contact.altPhoneNumber!.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _PhoneRow(
                            label: 'Alternative Phone Number',
                            number: contact.altPhoneNumber!,
                            onCall: () => triggerSingleCall(
                              context,
                              contact,
                              useAlternativeNumber: true,
                            ),
                            onCopy: () =>
                                _copyNumber(context, contact.altPhoneNumber!),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Calling method on ${state.currentPlatformCode}: ${AppTheme.formatMethodLabel(state.activeCallingMethod)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (contact.address != null &&
                            contact.address!.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _InfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'Address',
                            value: contact.address!,
                          ),
                        ],
                        if (contact.description != null &&
                            contact.description!.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _InfoRow(
                            icon: Icons.notes_rounded,
                            label: 'Description / Notes',
                            value: contact.description!,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                        child: Text(
                          'Call History for ${contact.name}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Divider(height: 1),
                      if (history.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No calls logged for this contact yet.'),
                        )
                      else
                        for (int i = 0; i < history.length; i++) ...[
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppTheme.statusColor(history[i].callStatus)
                                      .withValues(alpha: 0.12),
                              child: Icon(
                                Icons.call_made_rounded,
                                size: 18,
                                color:
                                    AppTheme.statusColor(history[i].callStatus),
                              ),
                            ),
                            title: Text(history[i].phoneNumber),
                            subtitle: Text(
                              '${dateFmt.format(history[i].calledAt.toLocal())}\n'
                              '${history[i].platform} • ${AppTheme.formatMethodLabel(history[i].callingMethod)}',
                            ),
                            isThreeLine: true,
                            trailing:
                                StatusBadge(status: history[i].callStatus),
                          ),
                          if (i < history.length - 1) const Divider(height: 1),
                        ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneRow extends StatelessWidget {
  final String label;
  final String number;
  final VoidCallback onCall;
  final VoidCallback onCopy;

  const _PhoneRow({
    required this.label,
    required this.number,
    required this.onCall,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              number,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.outlined(
              tooltip: 'Copy number',
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 18),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.callEmerald,
                foregroundColor: Colors.white,
              ),
              onPressed: onCall,
              icon: const Icon(Icons.call_rounded, size: 18),
              label: const Text('Call'),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
