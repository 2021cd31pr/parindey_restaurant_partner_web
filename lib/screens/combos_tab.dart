import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/combo.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_edit_combo_dialog.dart';

class CombosTab extends StatelessWidget {
  const CombosTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final currencyFormatter = NumberFormat.currency(symbol: '\u20B9', decimalDigits: 0);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: RefreshIndicator(
        onRefresh: () => provider.fetchCombos(),
        color: AppColors.pureBlack,
        child: (provider.isLoadingCombos && provider.combos.isEmpty)
            ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
            : provider.combos.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_offer_outlined, size: 56, color: AppColors.mutedText),
                        SizedBox(height: 12),
                        Text(
                          'No combo deals configured',
                          style: TextStyle(fontSize: 17, color: AppColors.pureBlack, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Create special meal combos & promotional discounts',
                          style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
                    itemCount: provider.combos.length,
                    itemBuilder: (context, index) {
                      final combo = provider.combos[index];
                      return _buildComboCard(context, combo, provider, currencyFormatter);
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.pureBlack,
        foregroundColor: AppColors.pureWhite,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Combo Deal', style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const AddEditComboDialog(),
          );
        },
      ),
    );
  }

  Widget _buildComboCard(BuildContext context, Combo combo, PartnerProvider provider, NumberFormat currencyFormatter) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 150,
                width: double.infinity,
                color: AppColors.subtleSurface,
                child: combo.imageUrl != null && combo.imageUrl!.isNotEmpty
                    ? Image.network(
                        combo.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => const Center(
                          child: Icon(Icons.dinner_dining_rounded, size: 48, color: AppColors.mutedText),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.dinner_dining_rounded, size: 48, color: AppColors.mutedText),
                      ),
              ),
              if (combo.discountPercentage != null && combo.discountPercentage! > 0)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.pureBlack,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${combo.discountPercentage!.toStringAsFixed(0)}% OFF COMBO',
                      style: const TextStyle(
                        color: AppColors.pureWhite,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Text(
                        combo.available ? 'Active Deal' : 'Disabled',
                        style: TextStyle(
                          color: combo.available ? AppColors.successGreenDark : AppColors.errorRed,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Switch(
                        value: combo.available,
                        activeTrackColor: AppColors.successGreen,
                        activeThumbColor: AppColors.pureWhite,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (_) => provider.toggleComboAvailability(combo),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        combo.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pureBlack,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.errorRed),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Combo'),
                            content: Text('Are you sure you want to delete "${combo.name}"?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.errorRed,
                                  foregroundColor: AppColors.pureWhite,
                                ),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  provider.deleteCombo(combo.id);
                                },
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                if (combo.itemsDescription != null && combo.itemsDescription!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.subtleSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.restaurant_menu, size: 15, color: AppColors.pureBlack),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            combo.itemsDescription!,
                            style: const TextStyle(fontSize: 12, color: AppColors.pureBlack, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (combo.description != null && combo.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    combo.description!,
                    style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      currencyFormatter.format(combo.price),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.pureBlack,
                      ),
                    ),
                    if (combo.originalPrice != null && combo.originalPrice! > combo.price) ...[
                      const SizedBox(width: 10),
                      Text(
                        currencyFormatter.format(combo.originalPrice),
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.mutedText,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}