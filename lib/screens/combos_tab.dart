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
    final currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => provider.fetchCombos(),
        color: AppColors.primaryOrange,
        child: (provider.isLoadingCombos && provider.combos.isEmpty)
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
            : provider.combos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_offer_outlined, size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 12),
                        const Text(
                          'No combo deals configured',
                          style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Create special meal combos & promotional discounts',
                          style: TextStyle(fontSize: 12, color: Colors.white38),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: provider.combos.length,
                    itemBuilder: (context, index) {
                      final combo = provider.combos[index];
                      return _buildComboCard(context, combo, provider, currencyFormatter);
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryOrange,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Combo Deal', style: TextStyle(fontWeight: FontWeight.bold)),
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
          // Banner Image with discount badge
          Stack(
            children: [
              Container(
                height: 140,
                width: double.infinity,
                color: AppColors.darkSurface,
                child: combo.imageUrl != null && combo.imageUrl!.isNotEmpty
                    ? Image.network(
                        combo.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => const Center(
                          child: Icon(Icons.dinner_dining_rounded, size: 50, color: Colors.white24),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.dinner_dining_rounded, size: 50, color: Colors.white24),
                      ),
              ),
              if (combo.discountPercentage != null && combo.discountPercentage! > 0)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Colors.black45, blurRadius: 4),
                      ],
                    ),
                    child: Text(
                      '${combo.discountPercentage!.toStringAsFixed(0)}% OFF COMBO',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              // Availability status tag
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        combo.available ? 'Active Deal' : 'Disabled',
                        style: TextStyle(
                          color: combo.available ? Colors.green : Colors.grey,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Switch(
                        value: combo.available,
                        activeColor: AppColors.primaryOrange,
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
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Combo'),
                            content: Text('Are you sure you want to delete "${combo.name}"?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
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
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.darkSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.restaurant_menu, size: 16, color: AppColors.primaryOrange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            combo.itemsDescription!,
                            style: const TextStyle(fontSize: 12, color: Colors.white),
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
                    style: const TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      currencyFormatter.format(combo.price),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryOrange,
                      ),
                    ),
                    if (combo.originalPrice != null && combo.originalPrice! > combo.price) ...[
                      const SizedBox(width: 10),
                      Text(
                        currencyFormatter.format(combo.originalPrice),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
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
