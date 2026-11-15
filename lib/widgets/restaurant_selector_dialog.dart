import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class RestaurantSelectorDialog extends StatefulWidget {
  const RestaurantSelectorDialog({Key? key}) : super(key: key);

  @override
  State<RestaurantSelectorDialog> createState() => _RestaurantSelectorDialogState();
}

class _RestaurantSelectorDialogState extends State<RestaurantSelectorDialog> {
  late TextEditingController _customIdController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<PartnerProvider>(context, listen: false);
    _customIdController = TextEditingController(text: provider.activeRestaurantId);
  }

  @override
  void dispose() {
    _customIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);

    return AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.storefront_rounded, color: AppColors.primaryOrange),
          SizedBox(width: 8),
          Text('Select Restaurant'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Switch Active Restaurant',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            if (provider.availableRestaurants.isNotEmpty) ...[
              const Text('Available Outlets:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              ...provider.availableRestaurants.map((restaurant) {
                final isSelected = restaurant.id == provider.activeRestaurantId;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: isSelected ? AppColors.primaryOrange : Colors.grey[800],
                    child: Icon(
                      Icons.restaurant_rounded,
                      color: isSelected ? Colors.white : Colors.grey[400],
                      size: 20,
                    ),
                  ),
                  title: Text(
                    restaurant.name,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppColors.primaryOrange : Colors.white,
                    ),
                  ),
                  subtitle: Text(
                    restaurant.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primaryOrange) : null,
                  onTap: () {
                    provider.setActiveRestaurant(restaurant);
                    Navigator.of(context).pop();
                  },
                );
              }).toList(),
              const Divider(height: 24),
            ],
            const Text('Or Enter Custom Restaurant UUID:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _customIdController,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  labelText: 'Restaurant ID',
                  hintText: 'aec9b667-4f70-4e11-8551-231d6e1879d8',
                  prefixIcon: Icon(Icons.key_rounded, size: 18),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a valid UUID';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              provider.setCustomRestaurantId(_customIdController.text.trim());
              Navigator.of(context).pop();
            }
          },
          child: const Text('Apply ID'),
        ),
      ],
    );
  }
}
