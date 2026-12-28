import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class CategoryBadge extends StatelessWidget {
  final String name;
  final String colorHex;
  final String iconName;
  final bool compact;

  const CategoryBadge({
    super.key,
    required this.name,
    required this.colorHex,
    required this.iconName,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.parseHex(colorHex);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppTheme.categoryIcon(iconName), size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            name,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(status);
    final label = status.replaceAll('_', ' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class BackendStatusBanner extends StatelessWidget {
  final bool online;
  final String databaseMode;
  final VoidCallback onOpenSettings;

  const BackendStatusBanner({
    super.key,
    required this.online,
    required this.databaseMode,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    // Offline banner intentionally hidden; connection status is viewable in Settings.
    return const SizedBox.shrink();
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor:
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                child: Icon(icon,
                    size: 28, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ContactQuickTile extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onMessage;

  const ContactQuickTile({
    super.key,
    required this.contact,
    required this.onTap,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.parseHex(contact.categoryColorHex);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(
          AppTheme.categoryIcon(contact.categoryIconName),
          color: color,
          size: 20,
        ),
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
            const Icon(Icons.star_rounded, size: 16, color: Color(0xFFD97706)),
          ],
        ],
      ),
      subtitle: Text('${contact.phoneNumber}  •  ${contact.categoryName}'),
      trailing: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.callEmerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        onPressed: onMessage,
        icon: const Icon(Icons.sms_outlined, size: 16),
        label: const Text('SMS'),
      ),
    );
  }
}
