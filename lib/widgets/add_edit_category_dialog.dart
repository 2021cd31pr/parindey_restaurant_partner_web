import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/category.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class AddEditCategoryDialog extends StatefulWidget {
  final MenuCategory? category;

  const AddEditCategoryDialog({Key? key, this.category}) : super(key: key);

  @override
  State<AddEditCategoryDialog> createState() => _AddEditCategoryDialogState();
}

class _AddEditCategoryDialogState extends State<AddEditCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _orderController;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _descController = TextEditingController(text: widget.category?.description ?? '');
    _orderController = TextEditingController(
        text: (widget.category?.displayOrder ?? (Provider.of<PartnerProvider>(context, listen: false).categories.length + 1)).toString());
    _active = widget.category?.active ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final isEditing = widget.category != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Category' : 'Add Menu Category'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Category Name *',
                  hintText: 'e.g. Starters, Main Course',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Category name is required';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g. Appetizers & Soups',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Display Order',
                  hintText: '1, 2, 3...',
                ),
                validator: (val) {
                  if (val != null && val.isNotEmpty && int.tryParse(val) == null) {
                    return 'Enter a valid integer';
                  }
                  return null;
                },
              ),
              if (isEditing) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active Category'),
                  value: _active,
                  activeColor: AppColors.primaryOrange,
                  onChanged: (val) => setState(() => _active = val),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: provider.isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            foregroundColor: Colors.white,
          ),
          onPressed: provider.isSaving
              ? null
              : () async {
                  if (_formKey.currentState!.validate()) {
                    final order = int.tryParse(_orderController.text) ?? 1;
                    bool success = false;
                    if (isEditing) {
                      success = await provider.updateCategory(
                        widget.category!.id,
                        _nameController.text.trim(),
                        _descController.text.trim(),
                        order,
                        _active,
                      );
                    } else {
                      success = await provider.addCategory(
                        _nameController.text.trim(),
                        _descController.text.trim(),
                        order,
                      );
                    }
                    if (success && mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEditing ? 'Category updated!' : 'Category added successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  }
                },
          child: provider.isSaving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(isEditing ? 'Save Changes' : 'Create Category'),
        ),
      ],
    );
  }
}
