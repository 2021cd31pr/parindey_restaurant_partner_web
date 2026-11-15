import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({Key? key, required this.status}) : super(key: key);

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
      case 'NEW':
        return AppColors.statusNew;
      case 'CONFIRMED':
        return Colors.teal;
      case 'PREPARING':
      case 'KITCHEN':
        return AppColors.statusPreparing;
      case 'READY_FOR_PICKUP':
      case 'READY':
        return AppColors.statusReady;
      case 'OUT_FOR_DELIVERY':
        return AppColors.statusOut;
      case 'DELIVERED':
        return AppColors.statusDelivered;
      case 'CANCELLED':
        return AppColors.statusCancelled;
      default:
        return Colors.grey;
    }
  }

  String _getReadableText(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
        return 'NEW ORDER';
      case 'CONFIRMED':
        return 'CONFIRMED';
      case 'PREPARING':
        return 'IN KITCHEN';
      case 'READY_FOR_PICKUP':
        return 'READY';
      case 'OUT_FOR_DELIVERY':
        return 'ON THE WAY';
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
        return Icons.notifications_active_rounded;
      case 'CONFIRMED':
        return Icons.check_circle_outline_rounded;
      case 'PREPARING':
        return Icons.restaurant_rounded;
      case 'READY_FOR_PICKUP':
        return Icons.takeout_dining_rounded;
      case 'OUT_FOR_DELIVERY':
        return Icons.delivery_dining_rounded;
      case 'DELIVERED':
        return Icons.task_alt_rounded;
      case 'CANCELLED':
        return Icons.cancel_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getStatusIcon(status), size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            _getReadableText(status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
