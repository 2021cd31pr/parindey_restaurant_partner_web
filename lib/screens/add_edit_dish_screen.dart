import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../models/dish.dart';
import '../models/category.dart';
import '../providers/partner_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AddEditDishScreen extends StatefulWidget {
  final Dish? dish;

  const AddEditDishScreen({Key? key, this.dish}) : super(key: key);

  @override
  State<AddEditDishScreen> createState() => _AddEditDishScreenState();
}

class _AddEditDishScreenState extends State<AddEditDishScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  final PartnerApiService _apiService = PartnerApiService();

  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _originalPriceController;
  late TextEditingController _imageUrlController;

  String? _selectedCategoryId;
  bool _isVeg = true;
  bool _available = true;

  // Image Selection Mode: 0 = Camera/Gallery Upload, 1 = Web Image URL
  int _imageSelectionMode = 0;
  File? _pickedFile;
  bool _isUploadingImage = false;
  String? _uploadedImageUrl;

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

    if (dish?.imageUrl != null && dish!.imageUrl!.isNotEmpty) {
      _uploadedImageUrl = dish.imageUrl;
      _imageSelectionMode = 1; // Default to URL mode if editing existing image URL
    }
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

  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(source: source, imageQuality: 85);
      if (photo == null) return;

      setState(() {
        _pickedFile = File(photo.path);
        _isUploadingImage = true;
      });

      final provider = Provider.of<PartnerProvider>(context, listen: false);
      final uploadedUrl = await _apiService.uploadImage(
        _pickedFile!,
        token: provider.accessToken,
      );

      if (mounted) {
        setState(() {
          _isUploadingImage = false;
          if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
            _uploadedImageUrl = uploadedUrl;
            _imageUrlController.text = uploadedUrl;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_uploadedImageUrl != null ? 'Image uploaded successfully!' : 'Image selected locally.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image upload failed: ${e.toString()}'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = Provider.of<PartnerProvider>(context, listen: false);

    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      if (provider.categories.isNotEmpty) {
        _selectedCategoryId = provider.categories.first.id;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select or create a category first'), backgroundColor: Colors.redAccent),
        );
        return;
      }
    }

    final finalImageUrl = _imageSelectionMode == 0
        ? (_uploadedImageUrl ?? _imageUrlController.text.trim())
        : _imageUrlController.text.trim();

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
      // Add Dish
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
      // Edit Dish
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
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop(true);
    } else if (provider.errorMessage != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final isEdit = widget.dish != null;

    // Ensure initial category dropdown selection
    if ((_selectedCategoryId == null || _selectedCategoryId!.isEmpty) && provider.categories.isNotEmpty) {
      _selectedCategoryId = provider.categories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Dish' : 'Add New Dish'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: Text(provider.isSaving ? 'Saving...' : 'Save Dish'),
              onPressed: provider.isSaving ? null : _handleSave,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Image Selection Section ---
              const Text('🖼️ Dish Image', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
              const SizedBox(height: 10),

              // Image Selection Mode Toggle
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _imageSelectionMode = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _imageSelectionMode == 0 ? AppColors.primaryOrange : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt_outlined, size: 18, color: Colors.white),
                              SizedBox(width: 6),
                              Text('Camera / Gallery', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _imageSelectionMode = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _imageSelectionMode == 1 ? AppColors.primaryOrange : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.link_rounded, size: 18, color: Colors.white),
                              SizedBox(width: 6),
                              Text('Image URL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Mode 0: Camera / Gallery Pick Buttons
              if (_imageSelectionMode == 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryOrange,
                          side: const BorderSide(color: AppColors.primaryOrange),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.photo_camera_rounded),
                        label: const Text('Take Photo'),
                        onPressed: _isUploadingImage ? null : () => _pickAndUploadImage(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryAmber,
                          side: const BorderSide(color: AppColors.primaryAmber),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.photo_library_rounded),
                        label: const Text('From Gallery'),
                        onPressed: _isUploadingImage ? null : () => _pickAndUploadImage(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // Mode 1: Direct Image URL Field
                TextFormField(
                  controller: _imageUrlController,
                  onChanged: (val) => setState(() => _uploadedImageUrl = val.trim()),
                  decoration: const InputDecoration(
                    labelText: 'Web Image URL',
                    hintText: 'https://images.unsplash.com/...',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Live Image Preview Card
              if (_isUploadingImage)
                Container(
                  height: 140,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.darkCard,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: AppColors.primaryOrange),
                        SizedBox(height: 8),
                        Text('Uploading image to server...', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                )
              else if (_pickedFile != null || (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty))
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _pickedFile != null
                          ? Image.file(_pickedFile!, height: 160, width: double.infinity, fit: BoxFit.cover)
                          : Image.network(
                              _uploadedImageUrl!,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => Container(
                                height: 80,
                                color: AppColors.darkSurface,
                                alignment: Alignment.center,
                                child: const Text('Image preview unavailable', style: TextStyle(color: Colors.grey, fontSize: 12)),
                              ),
                            ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        radius: 16,
                        child: IconButton(
                          icon: const Icon(Icons.close, size: 16, color: Colors.white),
                          onPressed: () {
                            setState(() {
                              _pickedFile = null;
                              _uploadedImageUrl = null;
                              _imageUrlController.clear();
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 20),

              // --- Form Fields ---
              const Text('📝 Dish Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
              const SizedBox(height: 12),

              // Dish Name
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

              // Category Dropdown
              provider.isLoadingMenu
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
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

              // Price Fields Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Selling Price (₹) *',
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
                        labelText: 'MRP / Original Price (₹)',
                        hintText: '249',
                        prefixIcon: Icon(Icons.money_off_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Veg / Non-Veg Visual Toggle
              const Text('Food Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white70)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      avatar: Icon(Icons.fiber_manual_record, color: Colors.green.shade400, size: 16),
                      label: const Text('Pure Veg'),
                      selected: _isVeg,
                      selectedColor: Colors.green.shade900.withValues(alpha: 0.6),
                      backgroundColor: AppColors.darkSurface,
                      onSelected: (selected) {
                        if (selected) setState(() => _isVeg = true);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      avatar: Icon(Icons.fiber_manual_record, color: Colors.red.shade400, size: 16),
                      label: const Text('Non-Veg'),
                      selected: !_isVeg,
                      selectedColor: Colors.red.shade900.withValues(alpha: 0.6),
                      backgroundColor: AppColors.darkSurface,
                      onSelected: (selected) {
                        if (selected) setState(() => _isVeg = false);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // In Stock / Available Switch
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryOrange,
                title: const Text('In Stock / Available', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  _available ? 'Item is live for online orders' : 'Item is marked Sold Out',
                  style: TextStyle(fontSize: 12, color: _available ? Colors.green : Colors.grey),
                ),
                value: _available,
                onChanged: (val) => setState(() => _available = val),
              ),
              const SizedBox(height: 14),

              // Description
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Dish Description',
                  hintText: 'Rich cottage cheese gravy cooked in creamy butter sauce...',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
