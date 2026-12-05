import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/notification_model.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);
    final notifications = provider.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('In-App Notifications'),
        actions: [
          if (provider.unreadNotificationCount > 0)
            TextButton.icon(
              icon: const Icon(Icons.done_all, color: AppColors.primaryOrange, size: 18),
              label: const Text(
                'Mark All Read',
                style: TextStyle(color: AppColors.primaryOrange, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () => provider.markAllNotificationsAsRead(),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchNotifications(),
        color: AppColors.primaryOrange,
        child: (provider.isLoadingNotifications && notifications.isEmpty)
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
            : notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 12),
                        const Text(
                          'No notifications yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Order updates and system alerts will appear here',
                          style: TextStyle(fontSize: 12, color: Colors.white38),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      return _buildNotificationCard(context, item, provider);
                    },
                  ),
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel item, PartnerProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: item.read ? AppColors.darkCard : AppColors.darkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.read ? Colors.white10 : AppColors.primaryOrange.withValues(alpha: 0.6),
          width: item.read ? 1 : 1.5,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: item.read
              ? Colors.grey[800]
              : AppColors.primaryOrange.withValues(alpha: 0.2),
          child: Icon(
            item.title.contains('ORDER') || item.title.contains('Order')
                ? Icons.restaurant_rounded
                : Icons.notifications_active_rounded,
            color: item.read ? Colors.grey[400] : AppColors.primaryOrange,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.read ? FontWeight.normal : FontWeight.bold,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
            if (!item.read)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primaryOrange,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.message,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            if (item.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                item.createdAt!,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ],
        ),
        onTap: () {
          if (!item.read) {
            provider.markNotificationAsRead(item.id);
          }
        },
      ),
    );
  }
}
