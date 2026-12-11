import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({Key? key, required this.status}) : super(key: key);

  String _getReadableText(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
      case 'NEW':
        return 'NEW ORDER';
      case 'ACCEPTED':
        return 'ACCEPTED';
      case 'CONFIRMED':
        return 'CONFIRMED';
      case 'PREPARING':
        return 'PREPARING';
      case 'RIDER_ASSIGNED':
      case 'ASSIGNED_TO_ADMIN':
        return 'RIDER ASSIGNED';
      case 'OUT_FOR_PICKUP':
        return 'RIDER EN ROUTE';
      case 'REACHED_RESTAURANT':
        return 'RIDER ARRIVED';
      case 'READY_FOR_PICKUP':
      case 'READY':
        return 'READY';
      case 'OUT_FOR_DELIVERY':
        return 'OUT FOR DELIVERY';
      case 'ARRIVED_AT_CUSTOMER':
        return 'AT DOORSTEP';
      case 'DELIVERED':
        return 'DELIVERED';
      case 'CANCELLED':
        return 'CANCELLED';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
      case 'NEW':
        return Icons.notifications_active_rounded;
      case 'ACCEPTED':
      case 'CONFIRMED':
        return Icons.soup_kitchen_rounded;
      case 'PREPARING':
        return Icons.restaurant_rounded;
      case 'RIDER_ASSIGNED':
      case 'ASSIGNED_TO_ADMIN':
        return Icons.two_wheeler_rounded;
      case 'OUT_FOR_PICKUP':
      case 'REACHED_RESTAURANT':
        return Icons.directions_bike_rounded;
      case 'READY_FOR_PICKUP':
      case 'READY':
        return Icons.takeout_dining_rounded;
      case 'OUT_FOR_DELIVERY':
        return Icons.delivery_dining_rounded;
      case 'ARRIVED_AT_CUSTOMER':
        return Icons.door_front_door_rounded;
      case 'DELIVERED':
        return Icons.task_alt_rounded;
      case 'CANCELLED':
        return Icons.cancel_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final upper = status.toUpperCase();
    final isUrgent = upper == 'PLACED' || upper == 'NEW';
    final isCancelled = upper == 'CANCELLED';
    final isPositive = upper == 'DELIVERED' ||
        upper == 'READY_FOR_PICKUP' ||
        upper == 'READY' ||
        upper == 'ACCEPTED' ||
        upper == 'CONFIRMED';

    final Color bgColor = isUrgent
        ? AppColors.pureBlack
        : (isCancelled
            ? AppColors.errorRedBg
            : (isPositive ? AppColors.successGreenBg : AppColors.pureWhite));
    final Color fgColor = isUrgent
        ? AppColors.pureWhite
        : (isCancelled
            ? AppColors.errorRedDark
            : (isPositive ? AppColors.successGreenDark : AppColors.pureBlack));
    final Color borderColor = isUrgent
        ? AppColors.pureBlack
        : (isCancelled
            ? AppColors.errorRedBorder
            : (isPositive ? AppColors.successGreenBorder : AppColors.pureBlack));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getStatusIcon(status), size: 13, color: fgColor),
          const SizedBox(width: 5),
          Text(
            _getReadableText(status),
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}