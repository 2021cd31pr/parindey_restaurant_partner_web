import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/order.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/kitchen_countdown_timer.dart';

class LiveOrdersTab extends StatelessWidget {
  const LiveOrdersTab({Key? key}) : super(key: key);

  static const List<Map<String, String>> statusFilters = [
    {'label': 'All Orders', 'value': 'ALL'},
    {'label': 'New', 'value': 'PLACED'},
    {'label': 'Accepted', 'value': 'ACCEPTED'},
    {'label': 'Preparing', 'value': 'PREPARING'},
    {'label': 'Ready', 'value': 'READY_FOR_PICKUP'},
    {'label': 'Delivered', 'value': 'DELIVERED'},
  ];

  String _formatRupees(double amount) {
    final isWhole = (amount - amount.roundToDouble()).abs() < 0.005;
    final fmt = NumberFormat.currency(symbol: '\u20B9', decimalDigits: isWhole ? 0 : 2);
    return fmt.format(amount);
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.trim(),
    );
    try {
      await launchUrl(launchUri);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final currencyFormatter = NumberFormat.currency(symbol: '\u20B9', decimalDigits: 0);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.pureWhite,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: statusFilters.map((filter) {
                  final isSelected = provider.orderStatusFilter == filter['value'];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        filter['label']!,
                        style: TextStyle(
                          color: isSelected ? AppColors.pureWhite : AppColors.pureBlack,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 12.5,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.pureBlack,
                      backgroundColor: AppColors.subtleSurface,
                      side: BorderSide(color: isSelected ? AppColors.pureBlack : AppColors.border),
                      onSelected: (selected) {
                        if (selected) {
                          provider.setOrderStatusFilter(filter['value']!);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchOrders(),
              color: AppColors.pureBlack,
              child: (provider.isLoadingOrders && provider.orders.isEmpty)
                  ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
                  : provider.orders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.mutedText),
                              const SizedBox(height: 12),
                              const Text(
                                'No live orders found',
                                style: TextStyle(fontSize: 17, color: AppColors.pureBlack, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pull down to refresh live order stream',
                                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: provider.orders.length,
                          itemBuilder: (context, index) {
                            final order = provider.orders[index];
                            return _buildOrderCard(context, order, provider, currencyFormatter);
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order, PartnerProvider provider, NumberFormat currencyFormatter) {
    final status = order.status.toUpperCase();
    final isPrepActive = status == 'PLACED' ||
        status == 'NEW' ||
        status == 'ACCEPTED' ||
        status == 'PREPARING' ||
        status == 'RIDER_ASSIGNED' ||
        status == 'OUT_FOR_PICKUP' ||
        status == 'REACHED_RESTAURANT';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.subtleSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.receipt_outlined, color: AppColors.pureBlack, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          order.orderId.length > 12
                              ? '#${order.orderId.substring(0, 8)}...'
                              : '#${order.orderId}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.pureBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: order.status),
              ],
            ),
            const Divider(height: 22),

            if (isPrepActive) ...[
              KitchenCountdownTimer(order: order),
              const SizedBox(height: 12),
            ],

            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.subtleSurface,
                  child: const Icon(Icons.person_outline, size: 17, color: AppColors.pureBlack),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    order.customerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.pureBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: AppColors.subtleSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                children: order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.pureBlack,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '${item.quantity}x',
                            style: const TextStyle(
                              color: AppColors.pureWhite,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.dishName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.pureBlack,
                            ),
                          ),
                        ),
                        Text(
                          _formatRupees(item.subtotal),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pureBlack,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.subtleSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${order.paymentMethod ?? 'PAYMENT'} \u2022 ${order.paymentStatus ?? 'PAID'}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pureBlack,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Builder(
                  builder: (_) {
                    final isCancelled = status == 'CANCELLED';
                    final payoutAmount = isCancelled ? 0.0 : order.restaurantPayout;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isCancelled ? AppColors.errorRedBg : AppColors.successGreenBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCancelled ? AppColors.errorRedBorder : AppColors.successGreenBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isCancelled ? 'Cancelled: ' : 'You Get: ',
                            style: TextStyle(
                              color: isCancelled ? AppColors.errorRedDark : AppColors.successGreenDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _formatRupees(payoutAmount),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: isCancelled ? AppColors.errorRedDark : AppColors.successGreenDark,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            _buildActionButtons(context, order, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, OrderModel order, PartnerProvider provider) {
    final status = order.status.toUpperCase();

    if (status == 'PLACED' || status == 'NEW') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRedDark,
                side: const BorderSide(color: AppColors.errorRedBorder),
                backgroundColor: AppColors.errorRedBg,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Reject')),
              onPressed: () => _confirmUpdate(context, provider, order.orderId, 'CANCELLED', 'Reject order?'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
                foregroundColor: AppColors.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.soup_kitchen_rounded, size: 18),
              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Accept Order')),
              onPressed: () => provider.acceptOrder(order.orderId),
            ),
          ),
        ],
      );
    } else if (status == 'ACCEPTED' ||
        status == 'PREPARING' ||
        status == 'RIDER_ASSIGNED' ||
        status == 'OUT_FOR_PICKUP' ||
        status == 'REACHED_RESTAURANT') {
      return Column(
        children: [
          if (status == 'RIDER_ASSIGNED' || status == 'OUT_FOR_PICKUP' || status == 'REACHED_RESTAURANT') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.subtleSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rider Assigned: ${order.deliveryPartnerName ?? 'Delivery Partner'}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.pureBlack, fontSize: 13),
                        ),
                        if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
                          Text(
                            'Rider Phone: ${order.deliveryPartnerPhone}',
                            style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.phone_forwarded, color: AppColors.pureBlack, size: 20),
                      onPressed: () => _makePhoneCall(order.deliveryPartnerPhone!),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
                foregroundColor: AppColors.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.takeout_dining_rounded, size: 18),
              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Mark Food Ready')),
              onPressed: () => provider.updateOrderStatus(order.orderId, 'READY_FOR_PICKUP'),
            ),
          ),
        ],
      );
    } else if (status == 'READY_FOR_PICKUP') {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.successGreenBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.successGreenBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.takeout_dining_rounded, size: 18, color: AppColors.successGreenDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Food is packaged & ready on counter',
                    style: TextStyle(color: AppColors.successGreenDark, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.pureBlack,
                foregroundColor: AppColors.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.delivery_dining_rounded, size: 18),
              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Handover to Rider')),
              onPressed: () => provider.updateOrderStatus(order.orderId, 'OUT_FOR_DELIVERY'),
            ),
          ),
        ],
      );
    } else if (status == 'OUT_FOR_DELIVERY' || status == 'ARRIVED_AT_CUSTOMER') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.subtleSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Delivery Partner: ${order.deliveryPartnerName ?? 'En Route'}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.pureBlack, fontSize: 13.5),
                  ),
                  if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Rider Phone: ${order.deliveryPartnerPhone}',
                      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.phone_forwarded, color: AppColors.pureBlack, size: 22),
                tooltip: 'Call Delivery Boy',
                onPressed: () => _makePhoneCall(order.deliveryPartnerPhone!),
              ),
          ],
        ),
      );
    } else if (status == 'DELIVERED') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.successGreenBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.successGreenBorder),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 16, color: AppColors.successGreenDark),
            SizedBox(width: 6),
            Text(
              'Delivered & Completed',
              style: TextStyle(color: AppColors.successGreenDark, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ],
        ),
      );
    } else {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.errorRedBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.errorRedBorder),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel_outlined, size: 16, color: AppColors.errorRedDark),
            SizedBox(width: 6),
            Text(
              'Order Cancelled',
              style: TextStyle(fontSize: 12, color: AppColors.errorRedDark, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
  }

  void _confirmUpdate(BuildContext context, PartnerProvider provider, String orderId, String newStatus, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text('Are you sure you want to change order status to $newStatus?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus == 'CANCELLED' ? AppColors.errorRed : AppColors.pureBlack,
              foregroundColor: AppColors.pureWhite,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              provider.updateOrderStatus(orderId, newStatus);
            },
            child: Text(newStatus == 'CANCELLED' ? 'Reject Order' : 'Confirm'),
          ),
        ],
      ),
    );
  }
}