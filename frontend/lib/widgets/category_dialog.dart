import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/calling_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

const List<String> _categoryColors = [
  '#0F766E',
  '#1D4ED8',
  '#DC2626',
  '#EA580C',
  '#4338CA',
  '#0369A1',
  '#CA8A04',
  '#475569',
];

/// Opens a dialog to add a new category/group name or edit an existing one.
/// Returns the created/updated [ContactCategory], or null if cancelled.
Future<ContactCategory?> showCategoryDialog(
  BuildContext context, {
  ContactCategory? existing,
}) {
  return showDialog<ContactCategory>(
    context: context,
    builder: (_) => _CategoryDialog(existing: existing),
  );
}

class _CategoryDialog extends StatefulWidget {
  final ContactCategory? existing;

  const _CategoryDialog({this.existing});

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _conferenceController;
  late String _selectedColor;
  String? _errorText;
  String? _linkErrorText;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _descController =
        TextEditingController(text: widget.existing?.description ?? '');
    _conferenceController =
        TextEditingController(text: widget.existing?.conferenceLink ?? '');
    _selectedColor = widget.existing?.colorHex ?? _categoryColors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _conferenceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final confLink = _conferenceController.text.trim();
    final linkErr = CallingService.validateConferenceLink(confLink);
    if (name.isEmpty || linkErr != null) {
      setState(() {
        _errorText = name.isEmpty ? 'Group name is required.' : null;
        _linkErrorText = linkErr;
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
      _linkErrorText = null;
    });
    try {
      final state = context.read<AppState>();
      final saved = _isEditing
          ? await state.updateCategory(
              widget.existing!.id,
              name: name,
              description: _descController.text,
              colorHex: _selectedColor,
              conferenceLink: confLink.isEmpty ? null : confLink,
            )
          : await state.addCategory(
              name,
              _descController.text,
              _selectedColor,
              conferenceLink: confLink.isEmpty ? null : confLink,
            );
      if (mounted) Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Category / Group' : 'Add Category / Group'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Category / Group Name *',
                hintText: 'e.g., Family, Hostel Friends, Office Security',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Who belongs in this emergency group?',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _conferenceController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Conference Bridge / Room Link (optional)',
                hintText: 'https://meet.jit.si/kawach-family or sip:conf@pbx',
                helperText: 'Enables 1-click conference join + invite copy.',
                errorText: _linkErrorText,
                prefixIcon: const Icon(Icons.groups_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Group Color',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categoryColors
                  .map((hex) => InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _selectedColor = hex),
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: AppTheme.parseHex(hex),
                          child: _selectedColor.toUpperCase() ==
                                  hex.toUpperCase()
                              ? const Icon(Icons.check,
                                  size: 16, color: Colors.white)
                              : null,
                        ),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_isEditing ? 'Save Changes' : 'Create Group'),
        ),
      ],
    );
  }
}
