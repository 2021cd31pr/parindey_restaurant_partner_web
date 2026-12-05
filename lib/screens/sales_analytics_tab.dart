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
    final currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
    final stats = provider.salesAnalytics;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => provider.fetchSalesAnalytics(),
        color: AppColors.primaryOrange,
        child: (provider.isLoadingAnalytics && provider.salesAnalytics == null)
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Restaurant Overview Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryOrange.withOpacity(0.9),
                            AppColors.primaryAmber.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4)),
                        ],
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
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black38,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${stats?.rating ?? 4.5} (${stats?.ratingCount ?? 0})',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Live Restaurant Business Dashboard',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 4 Summary Metrics Grid
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.4,
                      children: [
                        _buildSummaryCard(
                          title: "Today's Sales",
                          amount: currencyFormatter.format(stats?.dailySales ?? 0),
                          icon: Icons.today_rounded,
                          color: Colors.blueAccent,
                        ),
                        _buildSummaryCard(
                          title: "Weekly Sales",
                          amount: currencyFormatter.format(stats?.weeklySales ?? 0),
                          icon: Icons.calendar_view_week_rounded,
                          color: Colors.purpleAccent,
                        ),
                        _buildSummaryCard(
                          title: "Monthly Sales",
                          amount: currencyFormatter.format(stats?.monthlySales ?? 0),
                          icon: Icons.calendar_month_rounded,
                          color: Colors.tealAccent,
                        ),
                        _buildSummaryCard(
                          title: "Total Revenue",
                          amount: currencyFormatter.format(stats?.totalRevenue ?? 0),
                          icon: Icons.account_balance_wallet_rounded,
                          color: AppColors.primaryOrange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Top Performing Dishes Section
                    const Text(
                      '🔥 Top Performing Dishes',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    if (stats == null || stats.topDishes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.darkCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text('No dish order stats yet', style: TextStyle(color: Colors.grey)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: stats.topDishes.length,
                        itemBuilder: (context, index) {
                          final topDish = stats.topDishes[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: index == 0
                                    ? Colors.amber
                                    : (index == 1 ? Colors.grey[400] : (index == 2 ? Colors.brown[400] : AppColors.darkSurface)),
                                child: Text(
                                  '#${index + 1}',
                                  style: TextStyle(
                                    color: index < 3 ? Colors.black : Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                topDish.dishName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              subtitle: Text(
                                'Unit Price: ${currencyFormatter.format(topDish.price)}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryOrange.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.primaryOrange.withOpacity(0.4)),
                                ),
                                child: Text(
                                  '${topDish.ordersCount} Orders',
                                  style: const TextStyle(
                                    color: AppColors.primaryOrange,
                                    fontWeight: FontWeight.bold,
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
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
              ),
              Icon(icon, color: color, size: 22),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
