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
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant KitchenCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.prepDeadline != widget.order.prepDeadline) {
      _calculateRemaining();
    }
  }

  void _calculateRemaining() {
    final deadline = widget.order.prepDeadline ?? DateTime.now().add(Duration(minutes: widget.order.prepTimeMinutes));
    final now = DateTime.now();
    setState(() {
      _remaining = deadline.difference(now);
    });
  }

  void _startTimer() {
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
    final isDelayed = _remaining.isNegative || _remaining.inSeconds <= 0;
    final absSeconds = _remaining.inSeconds.abs();
    final minutes = (absSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (absSeconds % 60).toString().padLeft(2, '0');

    final provider = Provider.of<PartnerProvider>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDelayed ? Colors.red.shade900.withValues(alpha: 0.25) : Colors.green.shade900.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDelayed ? Colors.redAccent : Colors.greenAccent,
          width: 1.2,
        ),
      ),
      child: Row(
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
                  const Text(
                    'Kitchen Prep Countdown',
                    style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isDelayed ? '00:00 - Delayed' : '$minutes:$seconds remaining',
                    style: TextStyle(
                      fontSize: 14,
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
            label: Text(
              widget.order.prepExtensionsCount > 0
                  ? '+5 Mins (${widget.order.prepExtensionsCount})'
                  : '+5 Mins',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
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
    );
  }
}
