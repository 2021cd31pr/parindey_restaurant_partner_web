import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class SalesAnalyticsTab extends StatelessWidget {
  const SalesAnalyticsTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final currencyFormatter = NumberFormat.currency(symbol: '\u20B9', decimalDigits: 0);
    final stats = provider.salesAnalytics;
    final screenWidth = MediaQuery.of(context).size.width;
    final gridColumns = screenWidth >= 850 ? 4 : 2;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: RefreshIndicator(
        onRefresh: () => provider.fetchSalesAnalytics(),
        color: AppColors.pureBlack,
        child: (provider.isLoadingAnalytics && provider.salesAnalytics == null)
            ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimal Monochrome Black Overview Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.pureBlack,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  stats?.restaurantName ?? provider.activeRestaurantName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.pureWhite,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.charcoal,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: AppColors.pureWhite, size: 17),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${stats?.rating ?? 4.5} (${stats?.ratingCount ?? 0})',
                                      style: const TextStyle(
                                        color: AppColors.pureWhite,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Live Restaurant Business Dashboard',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    GridView.count(
                      crossAxisCount: gridColumns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: screenWidth >= 850 ? 1.55 : 1.45,
                      children: [
                        _buildSummaryCard(
                          title: "Today's Sales",
                          amount: currencyFormatter.format(stats?.dailySales ?? 0),
                          icon: Icons.today_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Weekly Sales',
                          amount: currencyFormatter.format(stats?.weeklySales ?? 0),
                          icon: Icons.calendar_view_week_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Monthly Sales',
                          amount: currencyFormatter.format(stats?.monthlySales ?? 0),
                          icon: Icons.calendar_month_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Total Revenue',
                          amount: currencyFormatter.format(stats?.totalRevenue ?? 0),
                          icon: Icons.account_balance_wallet_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      'Top Performing Dishes',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.pureBlack,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (stats == null || stats.topDishes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Center(
                          child: Text('No dish order stats yet', style: TextStyle(color: AppColors.mutedText)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: stats.topDishes.length,
                        itemBuilder: (context, index) {
                          final topDish = stats.topDishes[index];
                          final isTop = index == 0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isTop ? AppColors.pureBlack : AppColors.subtleSurface,
                                child: Text(
                                  '#${index + 1}',
                                  style: TextStyle(
                                    color: isTop ? AppColors.pureWhite : AppColors.pureBlack,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                topDish.dishName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppColors.pureBlack,
                                ),
                              ),
                              subtitle: Text(
                                'Unit Price: ${currencyFormatter.format(topDish.price)}',
                                style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.subtleSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  '${topDish.ordersCount} Orders',
                                  style: const TextStyle(
                                    color: AppColors.pureBlack,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String amount,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, color: AppColors.pureBlack, size: 20),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.pureBlack,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}