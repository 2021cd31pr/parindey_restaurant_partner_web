import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/order.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class KitchenCountdownTimer extends StatefulWidget {
  final OrderModel order;

  const KitchenCountdownTimer({Key? key, required this.order}) : super(key: key);

  @override
  State<KitchenCountdownTimer> createState() => _KitchenCountdownTimerState();
}

class _KitchenCountdownTimerState extends State<KitchenCountdownTimer> {
  Timer? _timer;
  late int _remainingSeconds;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startPeriodicTick();
  }

  @override
  void didUpdateWidget(covariant KitchenCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.prepEndsAt != widget.order.prepEndsAt ||
        oldWidget.order.prepExtendedCount != widget.order.prepExtendedCount) {
      _calculateRemaining();
    }
  }

  void _calculateRemaining() {
    final deadline = (widget.order.prepEndsAt ?? widget.order.prepDeadline)?.toLocal() ??
        DateTime.now().add(Duration(minutes: widget.order.prepTimeMinutes));

    final diff = deadline.difference(DateTime.now());
    setState(() {
      _remainingSeconds = diff.inSeconds;
    });
  }

  void _startPeriodicTick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _calculateRemaining();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDelayed = _remainingSeconds <= 0;
    final absSecs = _remainingSeconds.abs();
    final minutes = (absSecs ~/ 60).toString().padLeft(2, '0');
    final seconds = (absSecs % 60).toString().padLeft(2, '0');

    final provider = Provider.of<PartnerProvider>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDelayed
            ? Colors.red.shade900.withValues(alpha: 0.25)
            : Colors.green.shade900.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDelayed ? Colors.redAccent : Colors.greenAccent,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isDelayed ? Icons.timer_off_rounded : Icons.timer_rounded,
                    color: isDelayed ? Colors.redAccent : Colors.greenAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Kitchen Prep Timer',
                            style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
                          ),
                          if (widget.order.prepExtendedCount > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.primaryOrange.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Added +5m (x${widget.order.prepExtendedCount})',
                                style: const TextStyle(fontSize: 9, color: AppColors.primaryOrange, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDelayed ? '00:00 (Delayed)' : '$minutes:$seconds remaining',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDelayed ? Colors.redAccent : Colors.greenAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // +5 Mins Extension Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.add_alarm_rounded, size: 14),
                label: const Text(
                  '+5 Mins',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  final success = await provider.extendPrepTime(widget.order.orderId, additionalMinutes: 5);
                  if (success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('⏱️ Kitchen prep time extended by +5 mins!'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
