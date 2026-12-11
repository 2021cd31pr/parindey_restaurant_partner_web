import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dish.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import 'image_input_section.dart';

class AddEditDishSheet extends StatefulWidget {
  final Dish? dish;

  const AddEditDishSheet({Key? key, this.dish}) : super(key: key);

  @override
  State<AddEditDishSheet> createState() => _AddEditDishSheetState();
}

class _AddEditDishSheetState extends State<AddEditDishSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _originalPriceController;
  late TextEditingController _discountController;
  late TextEditingController _imageUrlController;

  String? _selectedCategoryId;
  bool _isVeg = true;
  bool _available = true;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    final dish = widget.dish;
    _nameController = TextEditingController(text: dish?.name ?? '');
    _descController = TextEditingController(text: dish?.description ?? '');
    _priceController = TextEditingController(text: dish != null ? dish.price.toStringAsFixed(0) : '');
    _originalPriceController = TextEditingController(text: dish?.originalPrice != null ? dish!.originalPrice!.toStringAsFixed(0) : '');
    _discountController = TextEditingController(text: dish?.discountPercentage != null ? dish!.discountPercentage!.toStringAsFixed(0) : '');
    _imageUrlController = TextEditingController(text: dish?.imageUrl ?? '');

    _selectedCategoryId = dish?.categoryId;
    _isVeg = dish?.isVeg ?? true;
    _available = dish?.available ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _discountController.dispose();
    _imageUrlController.dispose();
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
    final categories = provider.categories;
    final isEditing = widget.dish != null;

    if (_selectedCategoryId == null && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Edit Dish' : 'Add New Dish',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.pureBlack),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.pureBlack),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Dish Name *',
                  hintText: 'e.g. Special Paneer Butter Masala',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Dish name is required';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                decoration: const InputDecoration(
                  labelText: 'Category *',
                ),
                items: categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Please select a category';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Rich creamy tomato butter gravy with fresh paneer',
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
                        labelText: 'Price (\u20B9) *',
                        hintText: '240',
                      ),
                      onChanged: (_) => _calculateDiscount(),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Enter price';
                        if (double.tryParse(val) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _originalPriceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Original (\u20B9)',
                        hintText: '280',
                      ),
                      onChanged: (_) => _calculateDiscount(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Discount %',
                        hintText: '14',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ImageInputSection(
                controller: _imageUrlController,
                label: 'Dish Image',
                urlHint: 'https://images.unsplash.com/...',
                token: provider.accessToken,
                onUploadingChanged: (uploading) => setState(() => _isUploadingImage = uploading),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.subtleSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isVeg ? AppColors.pureBlack : Colors.transparent,
                                  border: Border.all(color: AppColors.pureBlack, width: 2),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isVeg ? 'Veg' : 'Non-Veg',
                                style: const TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Switch(
                            value: _isVeg,
                            onChanged: (val) => setState(() => _isVeg = val),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.subtleSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _available ? 'In Stock' : 'Out',
                            style: const TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w600),
                          ),
                          Switch(
                            value: _available,
                            onChanged: (val) => setState(() => _available = val),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: (provider.isSaving || _isUploadingImage)
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            final price = double.parse(_priceController.text);
                            final originalPrice = double.tryParse(_originalPriceController.text);
                            final discount = double.tryParse(_discountController.text);
                            final imageUrl = _imageUrlController.text.trim();

                            bool success = false;
                            if (isEditing) {
                              success = await provider.updateDish(
                                dishId: widget.dish!.id,
                                name: _nameController.text.trim(),
                                description: _descController.text.trim(),
                                categoryId: _selectedCategoryId!,
                                price: price,
                                originalPrice: originalPrice,
                                discountPercentage: discount,
                                imageUrl: imageUrl,
                                isVeg: _isVeg,
                                available: _available,
                              );
                            } else {
                              success = await provider.addDish(
                                name: _nameController.text.trim(),
                                description: _descController.text.trim(),
                                categoryId: _selectedCategoryId!,
                                price: price,
                                originalPrice: originalPrice,
                                discountPercentage: discount,
                                imageUrl: imageUrl,
                                isVeg: _isVeg,
                                available: _available,
                              );
                            }

                            if (success && mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isEditing ? 'Dish updated!' : 'Dish added to menu!'),
                                ),
                              );
                            }
                          }
                        },
                  child: provider.isSaving
                      ? const CircularProgressIndicator(color: AppColors.pureWhite)
                      : Text(
                          isEditing ? 'Save Changes' : 'Add Dish to Menu',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}