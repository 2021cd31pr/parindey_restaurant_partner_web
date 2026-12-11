import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/partner_provider.dart';
import '../services/notification_buzzer_service.dart';
import '../services/firebase_messaging_service.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_selector_dialog.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'live_orders_tab.dart';
import 'menu_dishes_tab.dart';
import 'combos_tab.dart';
import 'sales_analytics_tab.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    LiveOrdersTab(),
    MenuDishesTab(),
    CombosTab(),
    SalesAnalyticsTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<PartnerProvider>(context, listen: false);

      // Start App-Wide Real-Time SSE Stream & Order Listener
      provider.startLiveOrderStream((newOrder) {
        if (mounted) {
          NotificationBuzzerService.showIncomingOrderDialog(
            context,
            orderId: newOrder.orderId,
            customerName: newOrder.customerName,
            onAccept: () => provider.acceptOrder(newOrder.orderId),
            onReject: () => provider.updateOrderStatus(newOrder.orderId, 'CANCELLED'),
          );
        }
      });

      // Wire Foreground & Tap Handling for FCM Messages (no-op on web)
      FirebaseMessagingService.init(
        onForegroundMessage: (data) {
          if (mounted) {
            provider.fetchOrders();
            provider.fetchNotifications();
            provider.fetchSalesAnalytics();

            final status = data['status']?.toString().toUpperCase();
            final orderId = data['orderId']?.toString() ?? 'Order';
            final customerName = data['customerName']?.toString() ?? 'Customer';

            if (status == 'PLACED' || status == 'NEW') {
              NotificationBuzzerService.showIncomingOrderDialog(
                context,
                orderId: orderId,
                customerName: customerName,
                onAccept: () => provider.acceptOrder(orderId),
                onReject: () => provider.updateOrderStatus(orderId, 'CANCELLED'),
              );
            }
          }
        },
        onNotificationTap: (orderId) {
          if (mounted) {
            setState(() => _currentIndex = 0);
            provider.fetchOrders();
          }
        },
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final provider = Provider.of<PartnerProvider>(context, listen: false);
      provider.refreshAll();
      provider.startLiveOrderStream((newOrder) {
        if (mounted) {
          NotificationBuzzerService.showIncomingOrderDialog(
            context,
            orderId: newOrder.orderId,
            customerName: newOrder.customerName,
            onAccept: () => provider.acceptOrder(newOrder.orderId),
            onReject: () => provider.updateOrderStatus(newOrder.orderId, 'CANCELLED'),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final provider = Provider.of<PartnerProvider>(context, listen: false);
    provider.stopLiveOrderStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PartnerProvider>(context);

    final newOrdersCount = provider.orders
        .where((o) => o.status.toUpperCase() == 'PLACED' || o.status.toUpperCase() == 'NEW')
        .length;
    final unreadNotifications = provider.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (ctx, err, stack) => const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.pureBlack,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Parindey Partner',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppColors.pureBlack,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => const RestaurantSelectorDialog(),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        provider.activeRestaurantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.pureBlack,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down, size: 15, color: AppColors.pureBlack),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined, color: AppColors.pureBlack),
                if (unreadNotifications > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.pureBlack,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$unreadNotifications',
                        style: const TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.pureBlack),
            tooltip: 'Refresh Data',
            onPressed: () {
              provider.refreshAll();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Refreshing partner data...'), duration: Duration(seconds: 1)),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.pureBlack),
            onSelected: (val) async {
              if (val == 'logout') {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to log out of Parindey Partner?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await provider.logout();
                          if (mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                            );
                          }
                        },
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, color: AppColors.pureBlack, size: 18),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (!provider.isAcceptingOrders)
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.pureBlack,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Row(
                    children: [
                      const Icon(Icons.pause_circle_filled_rounded, color: AppColors.pureWhite, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Shop is currently NOT taking orders',
                          style: TextStyle(color: AppColors.pureWhite, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.pureWhite,
                          foregroundColor: AppColors.pureBlack,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: provider.isTogglingAvailability
                            ? null
                            : () => provider.toggleAcceptingOrders(true),
                        child: const Text('Go Online', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: _tabs[_currentIndex],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.receipt_long_rounded),
                  if (newOrdersCount > 0)
                    Positioned(
                      right: -7,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.pureBlack,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$newOrdersCount',
                          style: const TextStyle(
                            color: AppColors.pureWhite,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              label: 'Orders',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu_rounded),
              label: 'Menu',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.local_offer_rounded),
              label: 'Deals',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.analytics_rounded),
              label: 'Sales',
            ),
          ],
        ),
      ),
    );
  }
}