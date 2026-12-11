import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/combo.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import 'image_input_section.dart';

class AddEditComboDialog extends StatefulWidget {
  final Combo? combo;

  const AddEditComboDialog({Key? key, this.combo}) : super(key: key);

  @override
  State<AddEditComboDialog> createState() => _AddEditComboDialogState();
}

class _AddEditComboDialogState extends State<AddEditComboDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _originalPriceController;
  late TextEditingController _discountController;
  late TextEditingController _imageUrlController;
  late TextEditingController _itemsDescController;
  bool _available = true;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final combo = widget.combo;
    _nameController = TextEditingController(text: combo?.name ?? '');
    _descController = TextEditingController(text: combo?.description ?? '');
    _priceController = TextEditingController(text: combo != null ? combo.price.toStringAsFixed(0) : '');
    _originalPriceController = TextEditingController(text: combo?.originalPrice != null ? combo!.originalPrice!.toStringAsFixed(0) : '');
    _discountController = TextEditingController(text: combo?.discountPercentage != null ? combo!.discountPercentage!.toStringAsFixed(0) : '');
    _imageUrlController = TextEditingController(text: combo?.imageUrl ?? '');
    _itemsDescController = TextEditingController(text: combo?.itemsDescription ?? '');
    _available = combo?.available ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _discountController.dispose();
    _imageUrlController.dispose();
    _itemsDescController.dispose();
    super.dispose();
  }

  void _calculateDiscount() {
    final price = double.tryParse(_priceController.text);
    final orig = double.tryParse(_originalPriceController.text);
    if (price != null && orig != null && orig > price) {
      final discount = (((orig - price) / orig) * 100).roundToDouble();
      _discountController.text = discount.toStringAsFixed(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final isEditing = widget.combo != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Combo Deal' : 'Add New Combo Deal'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Combo Name *',
                    hintText: 'Super Meal Combo for 2',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Combo name required';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _itemsDescController,
                  decoration: const InputDecoration(
                    labelText: 'Included Items *',
                    hintText: '2 Biryani + 2 Butter Naan + 1 Paneer Masala + 2 Cokes',
                  ),
                  maxLines: 2,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Included items required';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Ideal for 2 people',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Combo Price (\u20B9) *',
                          hintText: '499',
                        ),
                        onChanged: (_) => _calculateDiscount(),
                        validator: (val) {
                          if (val == null || val.isEmpty) return 'Enter price';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _originalPriceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Original (\u20B9)',
                          hintText: '650',
                        ),
                        onChanged: (_) => _calculateDiscount(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _discountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Discount %',
                          hintText: '23',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ImageInputSection(
                  controller: _imageUrlController,
                  label: 'Combo Image',
                  urlHint: 'https://example.com/combo.jpg',
                  token: provider.accessToken,
                  onUploadingChanged: (uploading) => setState(() => _isUploadingImage = uploading),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available Deal', style: TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w600)),
                  value: _available,
                  onChanged: (val) => setState(() => _available = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: (provider.isSaving || _isUploadingImage) ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: (provider.isSaving || _isUploadingImage)
              ? null
              : () async {
                  if (_formKey.currentState!.validate()) {
                    final price = double.parse(_priceController.text);
                    final orig = double.tryParse(_originalPriceController.text);
                    final discount = double.tryParse(_discountController.text);

                    final success = await provider.addCombo(
                      name: _nameController.text.trim(),
                      description: _descController.text.trim(),
                      price: price,
                      originalPrice: orig,
                      discountPercentage: discount,
                      imageUrl: _imageUrlController.text.trim(),
                      available: _available,
                      itemsDescription: _itemsDescController.text.trim(),
                    );

                    if (success && mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Combo deal created successfully!'),
                        ),
                      );
                    }
                  }
                },
          child: provider.isSaving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.pureWhite))
              : Text(isEditing ? 'Save Changes' : 'Create Combo'),
        ),
      ],
    );
  }
}