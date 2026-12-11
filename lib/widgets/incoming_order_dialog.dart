import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';

class IncomingOrderDialog extends StatefulWidget {
  final OrderModel order;
  final String restaurantName;
  final int pendingCount;
  final void Function(int prepTimeMinutes) onAccept;
  final VoidCallback onReject;
  final ValueChanged<bool>? onToggleMute;

  const IncomingOrderDialog({
    super.key,
    required this.order,
    required this.restaurantName,
    this.pendingCount = 1,
    required this.onAccept,
    required this.onReject,
    this.onToggleMute,
  });

  @override
  State<IncomingOrderDialog> createState() => _IncomingOrderDialogState();
}

class _IncomingOrderDialogState extends State<IncomingOrderDialog> {
  late int _prepMinutes;
  late int _remainingAcceptSeconds;
  Timer? _countdownTimer;
  bool _isMuted = false;
  bool _copiedId = false;

  @override
  void initState() {
    super.initState();
    final initialPrep = widget.order.prepTimeMinutes;
    _prepMinutes = initialPrep >= 5 ? ((initialPrep / 5).round() * 5).clamp(5, 60) : 10;
    _remainingAcceptSeconds = 300;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingAcceptSeconds > 0) {
        setState(() => _remainingAcceptSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatCountdown(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatRupees(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.005) {
      return '\u20B9${rounded.toStringAsFixed(0)}';
    }
    return '\u20B9${value.toStringAsFixed(2)}';
  }

  String _formatTimestamp(String? iso) {
    if (iso == null || iso.trim().isEmpty) {
      return DateFormat('d MMM, h:mm a').format(DateTime.now());
    }
    final parsed = DateTime.tryParse(iso.trim());
    if (parsed == null) return iso;
    return DateFormat('d MMM, h:mm a').format(parsed.toLocal());
  }

  String _shortOrderId(String id) {
    if (id.isEmpty) return 'NEW';
    final clean = id.replaceAll('#', '');
    return clean.length > 8 ? clean.substring(0, 8).toUpperCase() : clean.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final totalUnits = order.items.isNotEmpty
        ? order.items.fold<int>(0, (sum, i) => sum + (i.quantity > 0 ? i.quantity : 1))
        : 0;
    final orderTitleCount = widget.pendingCount > 1
        ? '${widget.pendingCount} new orders'
        : '1 new order';
    final effectiveRestaurant = (order.restaurantName != null && order.restaurantName!.isNotEmpty)
        ? order.restaurantName!
        : widget.restaurantName;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 460, maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.pureBlack, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Dark Header Bar ("1 new order" + Sound Toggle)
              Container(
                color: AppColors.pureBlack,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: AppColors.successGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        orderTitleCount,
                        style: const TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() => _isMuted = !_isMuted);
                        widget.onToggleMute?.call(_isMuted);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.charcoal,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF3F3F46)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                              size: 16,
                              color: AppColors.pureWhite,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isMuted ? 'Muted' : 'Alarm',
                              style: const TextStyle(
                                color: AppColors.pureWhite,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Body Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Order ID + Copy + Timestamp
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '#${_shortOrderId(order.orderId)}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.pureBlack,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () {
                                        Clipboard.setData(ClipboardData(text: order.orderId));
                                        setState(() => _copiedId = true);
                                        Future.delayed(const Duration(seconds: 2), () {
                                          if (mounted) setState(() => _copiedId = false);
                                        });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          _copiedId ? Icons.check_rounded : Icons.copy_rounded,
                                          size: 15,
                                          color: _copiedId ? AppColors.successGreen : AppColors.mutedText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (effectiveRestaurant.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    effectiveRestaurant,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.secondaryText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  "${order.customerName}'s order",
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.pureBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _formatTimestamp(order.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.secondaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 24, color: AppColors.border),

                      // Details Header Row
                      Row(
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 17, color: AppColors.secondaryText),
                          const SizedBox(width: 6),
                          const Text(
                            'Details',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.pureBlack,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            order.items.isNotEmpty
                                ? '$totalUnits item${totalUnits == 1 ? '' : 's'}'
                                : 'New order',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Itemized Dish List
                      if (order.items.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.subtleSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'Order items are syncing... Tap Refresh if details take a moment.',
                            style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.subtleSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: List.generate(order.items.length, (idx) {
                              final item = order.items[idx];
                              final isNonVeg = item.isVeg == false;
                              final dotColor = isNonVeg ? AppColors.nonVegRed : AppColors.vegGreen;
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: idx == 0 ? 2 : 8,
                                  bottom: idx == order.items.length - 1 ? 2 : 0,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 3),
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        border: Border.all(color: dotColor, width: 1.4),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 6.5,
                                          height: 6.5,
                                          decoration: BoxDecoration(
                                            color: dotColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        '${item.quantity} x ${item.dishName}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.pureBlack,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _formatRupees(item.subtotal),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.pureBlack,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                        ),

                      const SizedBox(height: 12),

                      // Payout Summary Bar ("You Get" instead of customer total)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.successGreenBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.successGreenBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '${order.paymentMethod ?? 'ONLINE'} \u2022 ${order.paymentStatus ?? 'PAID'}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.pureBlack,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'You Get  ',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.successGreenDark,
                                  ),
                                ),
                                Text(
                                  _formatRupees(order.restaurantPayout),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.successGreenDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Preparation Time Selector
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Preparation time',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(width: 14),
                          _prepStepButton(
                            icon: Icons.remove,
                            enabled: _prepMinutes > 5,
                            onTap: () {
                              if (_prepMinutes > 5) {
                                setState(() => _prepMinutes = (_prepMinutes - 5).clamp(5, 60));
                              }
                            },
                          ),
                          SizedBox(
                            width: 72,
                            child: Text(
                              '$_prepMinutes mins',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.pureBlack,
                              ),
                            ),
                          ),
                          _prepStepButton(
                            icon: Icons.add,
                            enabled: _prepMinutes < 60,
                            onTap: () {
                              if (_prepMinutes < 60) {
                                setState(() => _prepMinutes = (_prepMinutes + 5).clamp(5, 60));
                              }
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Full-Width Accept Button with Live Timer
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.successGreen,
                            foregroundColor: AppColors.pureWhite,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.soup_kitchen_rounded, size: 19),
                          label: Text(
                            'Accept Order (${_formatCountdown(_remainingAcceptSeconds)})',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onPressed: () => widget.onAccept(_prepMinutes),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Reject Button
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.errorRedDark,
                            backgroundColor: AppColors.errorRedBg,
                            side: const BorderSide(color: AppColors.errorRedBorder, width: 1.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: widget.onReject,
                          child: const Text(
                            'Reject Order',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Alarm continues until the order is accepted or rejected.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prepStepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? AppColors.subtleSurface : AppColors.canvas,
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled ? AppColors.strongBorder : AppColors.border,
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.pureBlack : AppColors.mutedText,
        ),
      ),
    );
  }
}