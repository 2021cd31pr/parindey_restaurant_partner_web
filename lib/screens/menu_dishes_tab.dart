import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/dish.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_edit_dish_sheet.dart';

class MenuDishesTab extends StatelessWidget {
  const MenuDishesTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    // Filter dishes by category if a category chip is selected
    List<Dish> filteredDishes = provider.dishes;
    if (provider.selectedCategoryId != 'ALL') {
      filteredDishes = provider.dishes.where((d) => d.categoryId == provider.selectedCategoryId).toList();
    }

    return Scaffold(
      body: Column(
        children: [
          // Read-only Category Filter Chips Bar
          if (provider.categories.isNotEmpty)
            Container(
              color: AppColors.darkCard,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // "All" filter chip
                    ChoiceChip(
                      label: const Text('All Items'),
                      selected: provider.selectedCategoryId == 'ALL',
                      selectedColor: AppColors.primaryOrange,
                      backgroundColor: AppColors.darkSurface,
                      onSelected: (_) => provider.setSelectedCategoryId('ALL'),
                    ),
                    const SizedBox(width: 8),
                    // Read-only category filter chips
                    ...provider.categories.map((cat) {
                      final isSelected = provider.selectedCategoryId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cat.name),
                          selected: isSelected,
                          selectedColor: AppColors.primaryOrange,
                          backgroundColor: AppColors.darkSurface,
                          onSelected: (_) => provider.setSelectedCategoryId(cat.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

          // Dishes List View
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchCategoriesAndDishes(),
              color: AppColors.primaryOrange,
              child: provider.isLoadingMenu
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
                  : filteredDishes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.restaurant_menu_outlined, size: 64, color: Colors.grey[600]),
                              const SizedBox(height: 12),
                              const Text(
                                'No dishes found in menu',
                                style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tap "+ Add Dish" below to add item to your restaurant menu',
                                style: TextStyle(fontSize: 12, color: Colors.white38),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filteredDishes.length,
                          itemBuilder: (context, index) {
                            final dish = filteredDishes[index];
                            return _buildDishCard(context, dish, provider, currencyFormatter);
                          },
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryOrange,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Dish', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: AppColors.darkCard,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (_) => const AddEditDishSheet(),
          );
        },
      ),
    );
  }

  Widget _buildDishCard(BuildContext context, Dish dish, PartnerProvider provider, NumberFormat currencyFormatter) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dish Thumbnail
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 85,
                    height: 85,
                    color: AppColors.darkSurface,
                    child: dish.imageUrl != null && dish.imageUrl!.isNotEmpty
                        ? Image.network(
                            dish.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const Icon(Icons.fastfood_rounded, size: 40, color: Colors.white38),
                          )
                        : const Icon(Icons.fastfood_rounded, size: 40, color: Colors.white38),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.circle,
                      size: 10,
                      color: dish.isVeg ? AppColors.vegGreen : AppColors.nonVegRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          dish.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Availability Toggle Switch
                      Row(
                        children: [
                          Text(
                            dish.available ? 'In Stock' : 'Out',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: dish.available ? Colors.green : Colors.red,
                            ),
                          ),
                          Switch(
                            value: dish.available,
                            activeColor: AppColors.primaryOrange,
                            onChanged: (val) {
                              provider.toggleDishAvailability(dish);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (dish.description != null && dish.description!.isNotEmpty)
                    Text(
                      dish.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  const SizedBox(height: 8),

                  // Pricing & Discount
                  Row(
                    children: [
                      Text(
                        currencyFormatter.format(dish.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                      if (dish.originalPrice != null && dish.originalPrice! > dish.price) ...[
                        const SizedBox(width: 8),
                        Text(
                          currencyFormatter.format(dish.originalPrice),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                      if (dish.discountPercentage != null && dish.discountPercentage! > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${dish.discountPercentage!.toStringAsFixed(0)}% OFF',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Action PopUp Menu (Edit/Delete)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.grey),
              onSelected: (val) {
                if (val == 'edit') {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: AppColors.darkCard,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    builder: (_) => AddEditDishSheet(dish: dish),
                  );
                } else if (val == 'delete') {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Dish'),
                      content: Text('Are you sure you want to delete "${dish.name}" from your menu?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () {
                            Navigator.pop(ctx);
                            provider.deleteDish(dish.id);
                          },
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.redAccent))])),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
