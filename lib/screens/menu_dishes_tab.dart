import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/dish.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import 'add_edit_dish_screen.dart';

class MenuDishesTab extends StatelessWidget {
  const MenuDishesTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final currencyFormatter = NumberFormat.currency(symbol: '\u20B9', decimalDigits: 0);

    List<Dish> filteredDishes = provider.dishes;
    if (provider.selectedCategoryId != 'ALL') {
      filteredDishes = provider.dishes.where((d) => d.categoryId == provider.selectedCategoryId).toList();
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          if (provider.categories.isNotEmpty)
            Container(
              decoration: const BoxDecoration(
                color: AppColors.pureWhite,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        'All Items',
                        style: TextStyle(
                          color: provider.selectedCategoryId == 'ALL' ? AppColors.pureWhite : AppColors.pureBlack,
                          fontWeight: provider.selectedCategoryId == 'ALL' ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      selected: provider.selectedCategoryId == 'ALL',
                      selectedColor: AppColors.pureBlack,
                      backgroundColor: AppColors.subtleSurface,
                      side: BorderSide(
                        color: provider.selectedCategoryId == 'ALL' ? AppColors.pureBlack : AppColors.border,
                      ),
                      onSelected: (_) => provider.setSelectedCategoryId('ALL'),
                    ),
                    const SizedBox(width: 8),
                    ...provider.categories.map((cat) {
                      final isSelected = provider.selectedCategoryId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            cat.name,
                            style: TextStyle(
                              color: isSelected ? AppColors.pureWhite : AppColors.pureBlack,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.pureBlack,
                          backgroundColor: AppColors.subtleSurface,
                          side: BorderSide(color: isSelected ? AppColors.pureBlack : AppColors.border),
                          onSelected: (_) => provider.setSelectedCategoryId(cat.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchCategoriesAndDishes(),
              color: AppColors.pureBlack,
              child: (provider.isLoadingMenu && provider.dishes.isEmpty && provider.categories.isEmpty)
                  ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
                  : filteredDishes.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.restaurant_menu_outlined, size: 56, color: AppColors.mutedText),
                              SizedBox(height: 12),
                              Text(
                                'No dishes found in menu',
                                style: TextStyle(fontSize: 17, color: AppColors.pureBlack, fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Tap "+ Add Dish" below to add item to your restaurant menu',
                                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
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
        backgroundColor: AppColors.pureBlack,
        foregroundColor: AppColors.pureWhite,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Dish', style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditDishScreen()),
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
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 85,
                    height: 85,
                    color: AppColors.subtleSurface,
                    child: dish.imageUrl != null && dish.imageUrl!.isNotEmpty
                        ? Image.network(
                            dish.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const Icon(Icons.fastfood_rounded, size: 36, color: AppColors.mutedText),
                          )
                        : const Icon(Icons.fastfood_rounded, size: 36, color: AppColors.mutedText),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: dish.isVeg ? AppColors.successGreenBg : AppColors.errorRedBg,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: dish.isVeg ? AppColors.successGreenBorder : AppColors.errorRedBorder,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      dish.isVeg ? 'VEG' : 'NON-VEG',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: dish.isVeg ? AppColors.successGreenDark : AppColors.errorRedDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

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
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            color: AppColors.pureBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            dish.available ? 'In Stock' : 'Out',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: dish.available ? AppColors.successGreenDark : AppColors.errorRed,
                            ),
                          ),
                          Switch(
                            value: dish.available,
                            activeTrackColor: AppColors.successGreen,
                            activeThumbColor: AppColors.pureWhite,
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
                      style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                    ),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        currencyFormatter.format(dish.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pureBlack,
                        ),
                      ),
                      if (dish.originalPrice != null && dish.originalPrice! > dish.price)
                        Text(
                          currencyFormatter.format(dish.originalPrice),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.mutedText,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      if (dish.discountPercentage != null && dish.discountPercentage! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.successGreen,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${dish.discountPercentage!.toStringAsFixed(0)}% OFF',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.pureWhite,
                            ),
                          ),
                        ),
                      if (dish.rating != null && dish.rating! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.subtleSurface,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, size: 12, color: AppColors.pureBlack),
                              const SizedBox(width: 2),
                              Text(
                                dish.ratingCount > 0
                                    ? '${dish.rating!.toStringAsFixed(1)} (${dish.ratingCount})'
                                    : dish.rating!.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.pureBlack,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.secondaryText),
              onSelected: (val) {
                if (val == 'edit') {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AddEditDishScreen(dish: dish)),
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
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.errorRed,
                            foregroundColor: AppColors.pureWhite,
                          ),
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
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: AppColors.pureBlack),
                      SizedBox(width: 8),
                      Text('Edit', style: TextStyle(color: AppColors.pureBlack)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: AppColors.errorRed, size: 18),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: AppColors.errorRed, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}