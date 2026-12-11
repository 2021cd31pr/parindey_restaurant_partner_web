import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dish.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/image_input_section.dart';

class AddEditDishScreen extends StatefulWidget {
  final Dish? dish;

  const AddEditDishScreen({Key? key, this.dish}) : super(key: key);

  @override
  State<AddEditDishScreen> createState() => _AddEditDishScreenState();
}

class _AddEditDishScreenState extends State<AddEditDishScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _originalPriceController;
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
    _priceController = TextEditingController(text: dish?.price != null ? dish!.price.toString() : '');
    _originalPriceController = TextEditingController(text: dish?.originalPrice != null ? dish!.originalPrice.toString() : '');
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
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isUploadingImage) return;

    final provider = Provider.of<PartnerProvider>(context, listen: false);

    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      if (provider.categories.isNotEmpty) {
        _selectedCategoryId = provider.categories.first.id;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select or create a category first')),
        );
        return;
      }
    }

    final finalImageUrl = _imageUrlController.text.trim();
    final price = double.parse(_priceController.text.trim());
    final origPrice = _originalPriceController.text.trim().isNotEmpty
        ? double.tryParse(_originalPriceController.text.trim())
        : null;

    double? discountPct;
    if (origPrice != null && origPrice > price) {
      discountPct = ((origPrice - price) / origPrice) * 100;
    }

    bool success;
    if (widget.dish == null) {
      success = await provider.addDish(
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        categoryId: _selectedCategoryId!,
        price: price,
        originalPrice: origPrice,
        discountPercentage: discountPct,
        imageUrl: finalImageUrl,
        isVeg: _isVeg,
        available: _available,
      );
    } else {
      success = await provider.updateDish(
        dishId: widget.dish!.id,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        categoryId: _selectedCategoryId!,
        price: price,
        originalPrice: origPrice,
        discountPercentage: discountPct,
        imageUrl: finalImageUrl,
        isVeg: _isVeg,
        available: _available,
      );
    }

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.dish == null ? 'Dish created successfully!' : 'Dish updated successfully!'),
        ),
      );
      Navigator.of(context).pop(true);
    } else if (provider.errorMessage != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final isEdit = widget.dish != null;

    if ((_selectedCategoryId == null || _selectedCategoryId!.isEmpty) && provider.categories.isNotEmpty) {
      _selectedCategoryId = provider.categories.first.id;
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
        title: Text(isEdit ? 'Edit Dish' : 'Add New Dish'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save_rounded, size: 17),
              label: Text(provider.isSaving ? 'Saving...' : 'Save Dish'),
              onPressed: (provider.isSaving || _isUploadingImage) ? null : _handleSave,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ImageInputSection(
                        controller: _imageUrlController,
                        label: 'Dish Image',
                        urlHint: 'https://images.unsplash.com/...',
                        token: provider.accessToken,
                        onUploadingChanged: (uploading) => setState(() => _isUploadingImage = uploading),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Dish Details',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.pureBlack),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Dish Name *',
                          hintText: 'e.g. Special Paneer Butter Masala',
                          prefixIcon: Icon(Icons.restaurant_menu),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Dish name is required' : null,
                      ),
                      const SizedBox(height: 14),

                      provider.isLoadingMenu
                          ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
                          : DropdownButtonFormField<String>(
                              initialValue: _selectedCategoryId,
                              decoration: const InputDecoration(
                                labelText: 'Category *',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              items: provider.categories.map((cat) {
                                return DropdownMenuItem<String>(
                                  value: cat.id,
                                  child: Text(cat.name),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => _selectedCategoryId = val),
                              validator: (val) => val == null || val.isEmpty ? 'Category is required' : null,
                            ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Selling Price (\u20B9) *',
                                hintText: '199',
                                prefixIcon: Icon(Icons.currency_rupee),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Price is required';
                                if (double.tryParse(val.trim()) == null) return 'Enter a valid price';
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
                                labelText: 'MRP / Original Price (\u20B9)',
                                hintText: '249',
                                prefixIcon: Icon(Icons.money_off_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      const Text('Food Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.pureBlack)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              showCheckmark: false,
                              avatar: Icon(
                                Icons.circle,
                                color: _isVeg ? AppColors.pureWhite : AppColors.successGreen,
                                size: 12,
                              ),
                              label: Text(
                                'Pure Veg',
                                style: TextStyle(
                                  color: _isVeg ? AppColors.pureWhite : AppColors.pureBlack,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              selected: _isVeg,
                              selectedColor: AppColors.successGreen,
                              backgroundColor: AppColors.subtleSurface,
                              side: BorderSide(color: _isVeg ? AppColors.successGreen : AppColors.border),
                              onSelected: (selected) {
                                if (selected) setState(() => _isVeg = true);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChoiceChip(
                              showCheckmark: false,
                              avatar: Icon(
                                Icons.circle_outlined,
                                color: !_isVeg ? AppColors.pureWhite : AppColors.errorRed,
                                size: 12,
                              ),
                              label: Text(
                                'Non-Veg',
                                style: TextStyle(
                                  color: !_isVeg ? AppColors.pureWhite : AppColors.pureBlack,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              selected: !_isVeg,
                              selectedColor: AppColors.errorRed,
                              backgroundColor: AppColors.subtleSurface,
                              side: BorderSide(color: !_isVeg ? AppColors.errorRed : AppColors.border),
                              onSelected: (selected) {
                                if (selected) setState(() => _isVeg = false);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('In Stock / Available', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.pureBlack)),
                        subtitle: Text(
                          _available ? 'Item is live for online orders' : 'Item is marked Sold Out',
                          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                        ),
                        value: _available,
                        onChanged: (val) => setState(() => _available = val),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _descController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Dish Description',
                          hintText: 'Rich cottage cheese gravy cooked in creamy butter sauce...',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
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