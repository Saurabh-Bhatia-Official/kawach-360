import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/phone_validator.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/category_dialog.dart';

class ContactFormScreen extends StatefulWidget {
  final Contact? existing;

  const ContactFormScreen({super.key, this.existing});

  @override
  State<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends State<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _altPhoneController;
  late final TextEditingController _relationshipController;
  late final TextEditingController _addressController;
  late final TextEditingController _descriptionController;

  int? _categoryId;
  bool _favorite = false;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _phoneController = TextEditingController(text: e?.phoneNumber ?? '');
    _altPhoneController = TextEditingController(text: e?.altPhoneNumber ?? '');
    _relationshipController =
        TextEditingController(text: e?.relationship ?? '');
    _addressController = TextEditingController(text: e?.address ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _categoryId = e?.categoryId;
    _favorite = e?.favorite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _relationshipController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final state = context.read<AppState>();
    final categoryId = _categoryId ??
        (state.categories.isNotEmpty ? state.categories.first.id : null);
    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a category first.')),
      );
      return;
    }

    final input = ContactFormInput(
      name: _nameController.text,
      phoneNumber: _phoneController.text,
      altPhoneNumber: _altPhoneController.text,
      categoryId: categoryId,
      relationship: _relationshipController.text,
      address: _addressController.text,
      description: _descriptionController.text,
      favorite: _favorite,
    );

    // Warn before saving an accidental duplicate name or phone number (PRD v2.0).
    final duplicates = state.findDuplicates(
      name: input.name,
      phoneNumber: input.phoneNumber,
      excludeId: widget.existing?.id,
    );
    if (duplicates.isNotEmpty) {
      final firstMatch = duplicates.first;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.warningAmber),
              SizedBox(width: 8),
              Text('Possible Duplicate Contact'),
            ],
          ),
          content: Text(
            'A saved contact already matches this name or phone number:\n\n'
            '${firstMatch.name} (${firstMatch.phoneNumber})\n\n'
            'Do you still want to save this entry?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Review'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save Anyway'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      final Contact result;
      if (_isEditing) {
        result = await state.updateContact(widget.existing!.id, input);
      } else {
        result = await state.addContact(input);
      }
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.dangerRed,
          content: Text('Could not save contact: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<AppState>().categories;
    final selectedCatId = _categoryId != null &&
            categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Contact' : 'Add Emergency Contact'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contact Information',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Contact Name *',
                          hintText: 'e.g., Dr. Sharma or Home Landline',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Contact name is required';
                          }
                          if (v.trim().length > 120) {
                            return 'Maximum 120 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number *',
                          hintText: 'e.g., +91 98765 43210',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) =>
                            PhoneValidator.validate(v, required: true),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _altPhoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Alternative Phone Number (optional)',
                          hintText: 'Secondary or landline number',
                          prefixIcon: Icon(Icons.phone_forwarded_outlined),
                        ),
                        validator: (v) =>
                            PhoneValidator.validate(v, required: false),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: selectedCatId,
                              decoration: const InputDecoration(
                                labelText: 'Category / Group *',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              items: categories
                                  .map((c) => DropdownMenuItem(
                                        value: c.id,
                                        child: Text(c.name),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _categoryId = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: IconButton.outlined(
                              tooltip: 'Add Category / Group',
                              icon: const Icon(Icons.add_rounded),
                              onPressed: () async {
                                final created =
                                    await showCategoryDialog(context);
                                if (created != null && mounted) {
                                  setState(() => _categoryId = created.id);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _relationshipController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Relationship *',
                          hintText: 'e.g., Family Doctor, Parent, Building Guard',
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Relationship is required';
                          }
                          if (v.trim().length > 80) {
                            return 'Maximum 80 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Address (optional)',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description / Notes (optional)',
                          hintText:
                              'Availability hours, extensions, or special instructions',
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _favorite,
                        onChanged: (v) => setState(() => _favorite = v),
                        title: const Text('Pin as favorite contact'),
                        subtitle: const Text(
                            'Favorites appear at the top of your contacts list.'),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined, size: 18),
                            label: Text(
                                _isEditing ? 'Save Changes' : 'Save Contact'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
