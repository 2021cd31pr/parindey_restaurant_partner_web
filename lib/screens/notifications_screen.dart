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
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
        title: const Text('In-App Notifications'),
        actions: [
          if (provider.unreadNotificationCount > 0)
            TextButton.icon(
              icon: const Icon(Icons.done_all, color: AppColors.pureBlack, size: 18),
              label: const Text(
                'Mark All Read',
                style: TextStyle(color: AppColors.pureBlack, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () => provider.markAllNotificationsAsRead(),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: RefreshIndicator(
            onRefresh: () => provider.fetchNotifications(),
            color: AppColors.pureBlack,
            child: (provider.isLoadingNotifications && notifications.isEmpty)
                ? const Center(child: CircularProgressIndicator(color: AppColors.pureBlack))
                : notifications.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.notifications_off_outlined, size: 56, color: AppColors.mutedText),
                            SizedBox(height: 12),
                            Text(
                              'No notifications yet',
                              style: TextStyle(fontSize: 17, color: AppColors.pureBlack, fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Order updates and system alerts will appear here',
                              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: notifications.length,
                        itemBuilder: (context, index) {
                          final item = notifications[index];
                          return _buildNotificationCard(context, item, provider);
                        },
                      ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel item, PartnerProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: item.read ? AppColors.pureWhite : AppColors.subtleSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.read ? AppColors.border : AppColors.pureBlack,
          width: item.read ? 1 : 1.4,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: item.read ? AppColors.subtleSurface : AppColors.pureBlack,
          child: Icon(
            item.title.contains('ORDER') || item.title.contains('Order')
                ? Icons.restaurant_rounded
                : Icons.notifications_active_rounded,
            color: item.read ? AppColors.secondaryText : AppColors.pureWhite,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.pureBlack,
                ),
              ),
            ),
            if (!item.read)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.pureBlack,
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
              style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
            ),
            if (item.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                item.createdAt!,
                style: const TextStyle(fontSize: 10, color: AppColors.mutedText),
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