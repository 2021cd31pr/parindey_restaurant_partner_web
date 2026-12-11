import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class SalesAnalyticsTab extends StatelessWidget {
  const SalesAnalyticsTab({Key? key}) : super(key: key);

  String _formatRupees(double amount) {
    final isWhole = (amount - amount.roundToDouble()).abs() < 0.005;
    final fmt = NumberFormat.currency(symbol: '\u20B9', decimalDigits: isWhole ? 0 : 2);
    return fmt.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final stats = provider.salesAnalytics;
    final screenWidth = MediaQuery.of(context).size.width;
    final int gridColumns = screenWidth >= 850 ? 4 : 2;
    final double ratingVal = stats?.rating ?? 4.5;
    final Color starColor = ratingVal >= 4.0
        ? AppColors.successGreen
        : (ratingVal < 3.0 ? AppColors.errorRed : Colors.amber);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: RefreshIndicator(
        onRefresh: () => provider.fetchSalesAnalytics(),
        color: AppColors.pureBlack,
        child: (provider.isLoadingAnalytics && stats == null)
            ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                                    color: AppColors.pureWhite,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.star_rounded, color: starColor, size: 17),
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
                            'Your Net Restaurant Payouts (Excludes Cancelled Orders & Customer Fees)',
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
                          title: "Today's Payout",
                          amount: _formatRupees(stats?.dailySales ?? 0),
                          icon: Icons.today_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Weekly Payout',
                          amount: _formatRupees(stats?.weeklySales ?? 0),
                          icon: Icons.calendar_view_week_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Monthly Payout',
                          amount: _formatRupees(stats?.monthlySales ?? 0),
                          icon: Icons.calendar_month_rounded,
                        ),
                        _buildSummaryCard(
                          title: 'Total Earnings',
                          amount: _formatRupees(stats?.totalRevenue ?? 0),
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
                                'Your Price: ${_formatRupees(topDish.price)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.successGreenDark,
                                  fontWeight: FontWeight.w600,
                                ),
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
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.successGreenBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.successGreenDark, size: 17),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.successGreen,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}