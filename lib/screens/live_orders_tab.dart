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
    {'label': 'New 🔔', 'value': 'PLACED'},
    {'label': 'Accepted 🍳', 'value': 'ACCEPTED'},
    {'label': 'Preparing 👨‍🍳', 'value': 'PREPARING'},
    {'label': 'Ready 📦', 'value': 'READY_FOR_PICKUP'},
    {'label': 'Delivered 🏁', 'value': 'DELIVERED'},
  ];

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
    final currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: Column(
        children: [
          // Filter Tabs Bar
          Container(
            color: AppColors.darkCard,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: statusFilters.map((filter) {
                  final isSelected = provider.orderStatusFilter == filter['value'];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(
                        filter['label']!,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primaryOrange,
                      backgroundColor: AppColors.darkSurface,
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
          // Orders List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchOrders(),
              color: AppColors.primaryOrange,
              child: provider.isLoadingOrders
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
                  : provider.orders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[600]),
                              const SizedBox(height: 12),
                              const Text(
                                'No live orders found',
                                style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pull down to refresh live order stream',
                                style: TextStyle(fontSize: 12, color: Colors.white38),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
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
    final isPrepActive = status == 'PLACED' || status == 'NEW' || status == 'ACCEPTED' || status == 'PREPARING' || status == 'RIDER_ASSIGNED' || status == 'OUT_FOR_PICKUP' || status == 'REACHED_RESTAURANT';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.receipt_outlined, color: AppColors.primaryOrange, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.orderId.length > 12
                              ? '#${order.orderId.substring(0, 8)}...'
                              : '#${order.orderId}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: order.status),
              ],
            ),
            const Divider(height: 20, color: Colors.white12),

            // Live Kitchen Countdown Timer for ACCEPTED or PREPARING orders
            if (isPrepActive) ...[
              KitchenCountdownTimer(order: order),
              const SizedBox(height: 12),
            ],

            // Customer Info
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.darkSurface,
                  child: Icon(Icons.person_outline, size: 20, color: Colors.white70),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customerName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      if (order.customerPhone != null && order.customerPhone!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        GestureDetector(
                          onTap: () => _makePhoneCall(order.customerPhone!),
                          child: Row(
                            children: [
                              const Icon(Icons.phone, size: 12, color: AppColors.primaryOrange),
                              const SizedBox(width: 4),
                              Text(
                                order.customerPhone!,
                                style: const TextStyle(fontSize: 12, color: AppColors.primaryOrange, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (order.deliveryAddress != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primaryAmber),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                order.deliveryAddress!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (order.customerPhone != null && order.customerPhone!.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.phone_forwarded, color: AppColors.primaryOrange, size: 20),
                    tooltip: 'Call Customer',
                    onPressed: () => _makePhoneCall(order.customerPhone!),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Itemized Order List
            Container(
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                borderRadius: BorderRadius.circular(10),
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
                            color: AppColors.primaryOrange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.quantity}x',
                            style: const TextStyle(
                              color: AppColors.primaryOrange,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.dishName,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          currencyFormatter.format(item.subtotal),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Total & Payment Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (order.paymentStatus?.toUpperCase() == 'PAID')
                          ? Colors.green.withValues(alpha: 0.2)
                          : Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${order.paymentMethod ?? 'PAYMENT'} • ${order.paymentStatus ?? 'PAID'}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: (order.paymentStatus?.toUpperCase() == 'PAID') ? Colors.green : Colors.orange,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    const Text('Total: ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(
                      currencyFormatter.format(order.totalAmount),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryOrange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Action Buttons based on order status lifecycle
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
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 10),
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
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              icon: const Icon(Icons.soup_kitchen_rounded, size: 18),
              label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Accept Order')),
              onPressed: () => provider.acceptOrder(order.orderId),
            ),
          ),
        ],
      );
    } else if (status == 'ACCEPTED' || status == 'PREPARING' || status == 'RIDER_ASSIGNED' || status == 'OUT_FOR_PICKUP' || status == 'REACHED_RESTAURANT') {
      return Column(
        children: [
          if (status == 'RIDER_ASSIGNED' || status == 'OUT_FOR_PICKUP' || status == 'REACHED_RESTAURANT') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade900.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade400.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🛵 Rider Assigned: ${order.deliveryPartnerName ?? 'Delivery Partner'}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.lightBlueAccent, fontSize: 13),
                        ),
                        if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
                          Text(
                            '📞 Phone: ${order.deliveryPartnerPhone}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.phone_forwarded, color: Colors.lightBlueAccent, size: 20),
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
                backgroundColor: AppColors.statusReady,
                foregroundColor: Colors.white,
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
              color: Colors.green.shade900.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.shade400.withValues(alpha: 0.5)),
            ),
            child: const Row(
              children: [
                Icon(Icons.takeout_dining_rounded, size: 18, color: Colors.greenAccent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '📦 Food is packaged & ready on counter',
                    style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusOut,
                foregroundColor: Colors.white,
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
          color: Colors.green.shade900.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.green.shade400.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🚴 Delivery Partner: ${order.deliveryPartnerName ?? 'En Route'}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent, fontSize: 14),
                  ),
                  if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '📞 Phone: ${order.deliveryPartnerPhone}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            if (order.deliveryPartnerPhone != null && order.deliveryPartnerPhone!.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.phone_forwarded, color: Colors.greenAccent, size: 22),
                tooltip: 'Call Delivery Boy',
                onPressed: () => _makePhoneCall(order.deliveryPartnerPhone!),
              ),
          ],
        ),
      );
    } else if (status == 'DELIVERED') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.green.shade900.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.green.shade400.withValues(alpha: 0.5)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 16, color: Colors.greenAccent),
            SizedBox(width: 6),
            Text(
              '🟢 Delivered & Completed',
              style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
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
          color: AppColors.darkSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Order Cancelled ❌',
          style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.bold),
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              provider.updateOrderStatus(orderId, newStatus);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}
