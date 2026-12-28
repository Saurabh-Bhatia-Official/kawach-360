import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Shared helper to open the native SMS composer for ONE contact using the
/// user's default or custom emergency message.
Future<void> triggerSingleSms(
  BuildContext context,
  Contact contact, {
  bool useAlternativeNumber = false,
  String? customMessage,
}) async {
  final state = context.read<AppState>();
  final messenger = ScaffoldMessenger.of(context);
  final number =
      useAlternativeNumber ? contact.altPhoneNumber : contact.phoneNumber;
  if (number == null || number.trim().isEmpty) return;

  try {
    final outcome = await state.sendSingleSms(
      contact,
      useAlternativeNumber: useAlternativeNumber,
      customMessage: customMessage,
    );
    final ok = outcome.callStatus == 'HANDED_OFF' ||
        outcome.callStatus == 'COMPLETED';
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppTheme.callEmerald : AppTheme.warningAmber,
        content: Text('${contact.name} ($number) — ${outcome.message}'),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.dangerRed,
        content: Text('Could not open SMS composer: $e'),
      ),
    );
  }
}

/// Shared helper to initiate ONE individual call with optional confirmation dialog
/// and clear result feedback.
Future<void> triggerSingleCall(
  BuildContext context,
  Contact contact, {
  bool useAlternativeNumber = false,
}) async {
  final state = context.read<AppState>();
  final number =
      useAlternativeNumber ? contact.altPhoneNumber : contact.phoneNumber;
  if (number == null || number.trim().isEmpty) return;

  final methodLabel = AppTheme.formatMethodLabel(state.activeCallingMethod);
  final platform = state.currentPlatformCode;

  if (state.confirmBeforeCall) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.call_rounded, color: AppTheme.callEmerald),
            SizedBox(width: 10),
            Text('Call Contact'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contact.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              number,
              style: const TextStyle(fontSize: 15, letterSpacing: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'Platform: $platform\nMethod: $methodLabel',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.callEmerald,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.call_rounded, size: 18),
            label: const Text('Call Now'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }

  try {
    final outcome = await state.callSingleContact(
      contact,
      useAlternativeNumber: useAlternativeNumber,
    );
    if (!context.mounted) return;
    final ok = outcome.callStatus == 'HANDED_OFF' ||
        outcome.callStatus == 'COMPLETED' ||
        outcome.callStatus == 'INITIATED';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppTheme.callEmerald : AppTheme.warningAmber,
        content: Text(
          '${outcome.contactName} (${outcome.phoneNumber}) — ${outcome.message}',
        ),
      ),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.dangerRed,
        content: Text('Could not initiate call: $e'),
      ),
    );
  }
}

Future<bool> confirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.dangerRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result == true;
}
