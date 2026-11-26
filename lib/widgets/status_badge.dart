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
      case 'ACCEPTED':
      case 'CONFIRMED':
        return Colors.blue;
      case 'PREPARING':
      case 'KITCHEN':
        return AppColors.statusPreparing;
      case 'RIDER_ASSIGNED':
      case 'ASSIGNED_TO_ADMIN':
        return Colors.amber;
      case 'OUT_FOR_PICKUP':
        return Colors.orangeAccent;
      case 'REACHED_RESTAURANT':
        return Colors.deepOrangeAccent;
      case 'READY_FOR_PICKUP':
      case 'READY':
        return AppColors.statusReady;
      case 'OUT_FOR_DELIVERY':
        return AppColors.statusOut;
      case 'ARRIVED_AT_CUSTOMER':
        return Colors.tealAccent;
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
        return 'NEW ORDER 🔔';
      case 'ACCEPTED':
        return 'ACCEPTED 🍳';
      case 'CONFIRMED':
        return 'CONFIRMED';
      case 'PREPARING':
        return 'PREPARING 👨‍🍳';
      case 'RIDER_ASSIGNED':
      case 'ASSIGNED_TO_ADMIN':
        return 'RIDER ASSIGNED 🛵';
      case 'OUT_FOR_PICKUP':
        return 'RIDER EN ROUTE 🚴';
      case 'REACHED_RESTAURANT':
        return 'RIDER ARRIVED 🏁';
      case 'READY_FOR_PICKUP':
        return 'READY 📦';
      case 'OUT_FOR_DELIVERY':
        return 'OUT FOR DELIVERY 🛵';
      case 'ARRIVED_AT_CUSTOMER':
        return 'AT DOORSTEP 🚪';
      case 'DELIVERED':
        return 'DELIVERED 🟢';
      case 'CANCELLED':
        return 'CANCELLED ❌';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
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
        return Icons.takeout_dining_rounded;
      case 'OUT_FOR_DELIVERY':
        return Icons.delivery_dining_rounded;
      case 'ARRIVED_AT_CUSTOMER':
        return Icons.door_front_door_rounded;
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
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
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
