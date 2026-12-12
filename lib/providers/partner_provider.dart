import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/restaurant.dart';
import '../models/category.dart';
import '../models/dish.dart';
import '../models/combo.dart';
import '../models/order.dart';
import '../models/sales_analytics.dart';
import '../models/auth_response.dart';
import '../models/notification_model.dart';
import '../services/api_service.dart';
import '../services/firebase_messaging_service.dart';
import '../services/notification_buzzer_service.dart';

class PartnerProvider with ChangeNotifier {
  final PartnerApiService _apiService = PartnerApiService();

  // Auth State
  bool _isLoggedIn = false;
  bool _isLoggingIn = false;
  bool _isInitializingSession = true;
  String? _accessToken;
  String? _cityName;
  String? _loginError;

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoggingIn => _isLoggingIn;
  bool get isInitializingSession => _isInitializingSession;
  String? get accessToken => _accessToken;
  String? get cityName => _cityName;
  String? get loginError => _loginError;

  // Active Restaurant State
  String _activeRestaurantId = 'aec9b667-4f70-4e11-8551-231d6e1879d8';
  String _activeRestaurantName = 'Parindey Restaurant';
  List<Restaurant> _availableRestaurants = [];
  bool _isAcceptingOrders = true;
  bool _isTogglingAvailability = false;

  bool get isAcceptingOrders => _isAcceptingOrders;
  bool get isTogglingAvailability => _isTogglingAvailability;

  String get activeRestaurantId => _activeRestaurantId;
  String get activeRestaurantName => _activeRestaurantName;
  List<Restaurant> get availableRestaurants => _availableRestaurants;

  // Data Collections
  List<MenuCategory> _categories = [];
  List<Dish> _dishes = [];
  List<Combo> _combos = [];
  List<OrderModel> _orders = [];
  SalesAnalytics? _salesAnalytics;

  // Notifications State
  List<NotificationModel> _notifications = [];
  int _unreadNotificationCount = 0;

  List<MenuCategory> get categories => _categories;
  List<Dish> get dishes => _dishes;
  List<Combo> get combos => _combos;
  List<OrderModel> get orders => _orders;
  SalesAnalytics? get salesAnalytics => _salesAnalytics;
  List<NotificationModel> get notifications => _notifications;
  int get unreadNotificationCount => _unreadNotificationCount;

  // Filters
  String _orderStatusFilter = 'ALL';
  String _selectedCategoryId = 'ALL';

  String get orderStatusFilter => _orderStatusFilter;
  String get selectedCategoryId => _selectedCategoryId;

  // First-time Loaded Flags (prevents "No orders" flash before data arrives)
  bool _hasLoadedOrdersFirstTime = false;
  bool _hasLoadedMenuFirstTime = false;
  bool _hasLoadedCombosFirstTime = false;
  bool _hasLoadedAnalyticsFirstTime = false;

  bool get hasLoadedOrdersFirstTime => _hasLoadedOrdersFirstTime;
  bool get hasLoadedMenuFirstTime => _hasLoadedMenuFirstTime;
  bool get hasLoadedCombosFirstTime => _hasLoadedCombosFirstTime;
  bool get hasLoadedAnalyticsFirstTime => _hasLoadedAnalyticsFirstTime;

  // Loading States
  bool _isLoading = false;
  bool _isLoadingOrders = true;
  bool _isLoadingMenu = true;
  bool _isLoadingCombos = true;
  bool _isLoadingAnalytics = true;
  bool _isLoadingNotifications = false;
  bool _isSaving = false;

  bool get isLoading => _isLoading;
  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingMenu => _isLoadingMenu;
  bool get isLoadingCombos => _isLoadingCombos;
  bool get isLoadingAnalytics => _isLoadingAnalytics;
  bool get isLoadingNotifications => _isLoadingNotifications;
  bool get isSaving => _isSaving;

  // Real-time Stream & Backoff States
  bool _isSseConnected = false;
  int _reconnectDelaySeconds = 2;

  bool get isSseConnected => _isSseConnected;

  // Error Messages
  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  PartnerProvider() {
    _initSession();
  }

  Future<void> _initSession() async {
    _isInitializingSession = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLoggedIn = prefs.getBool('key_is_logged_in') ?? false;
      final savedId = prefs.getString('key_restaurant_id');
      final savedName = prefs.getString('key_restaurant_name');
      final savedToken = prefs.getString('key_access_token');
      final savedCity = prefs.getString('key_city_name');
      _isAcceptingOrders = prefs.getBool('key_accepting_orders') ?? true;

      if (savedLoggedIn || (savedId != null && savedId.isNotEmpty)) {
        _isLoggedIn = true;
        if (savedId != null && savedId.isNotEmpty) _activeRestaurantId = savedId;
        if (savedName != null && savedName.isNotEmpty) _activeRestaurantName = savedName;
        _accessToken = savedToken;
        _cityName = savedCity;
        await fetchRestaurants();
        await refreshAll();
        FirebaseMessagingService.registerFcmToken(_activeRestaurantId, token: _accessToken);
      }
    } catch (e) {
      // Safely ignore SharedPreferences plugin load exception if cold restarting
    } finally {
      _isInitializingSession = false;
      notifyListeners();
    }
  }

  // --- Auth Login & Logout ---
  Future<void> sendOwnerOtp(String phone) => _apiService.sendOwnerOtp(phone);

  Future<bool> login(String phone, String otp) async {
    _isLoggingIn = true;
    _loginError = null;
    notifyListeners();

    try {
      final jsonResponse = await _apiService.login(
        phone: phone.trim(),
        otp: otp.trim(),
      );

      final auth = AuthResponse.fromJson(jsonResponse);

      stopLiveOrderStream();
      NotificationBuzzerService.stopOrderBuzzer();
      _categories.clear();
      _dishes.clear();
      _combos.clear();
      _orders.clear();
      _notifications.clear();
      _unreadNotificationCount = 0;
      _salesAnalytics = null;
      _availableRestaurants = [];
      _hasLoadedOrdersFirstTime = false;
      _hasLoadedMenuFirstTime = false;
      _hasLoadedCombosFirstTime = false;
      _hasLoadedAnalyticsFirstTime = false;

      _activeRestaurantId = auth.restaurantId;
      _activeRestaurantName = auth.restaurantName.isNotEmpty
          ? auth.restaurantName
          : 'Parindey Restaurant';
      _cityName = auth.cityName;
      _accessToken = auth.accessToken;
      _isAcceptingOrders = auth.acceptingOrders;
      _isLoggedIn = true;

      // Persist in SharedPreferences safely
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('key_is_logged_in', true);
        await prefs.setString('key_restaurant_id', _activeRestaurantId);
        await prefs.setString('key_restaurant_name', _activeRestaurantName);
        if (_cityName != null) await prefs.setString('key_city_name', _cityName!);
        if (_accessToken != null) await prefs.setString('key_access_token', _accessToken!);
        await prefs.setBool('key_accepting_orders', _isAcceptingOrders);
      } catch (_) {}

      _isLoggingIn = false;
      notifyListeners();

      // Register FCM Token with Railway Backend
      FirebaseMessagingService.registerFcmToken(_activeRestaurantId, token: _accessToken);

      // Fetch fresh live backend data for logged in restaurant
      await refreshAll();
      return true;
    } catch (e) {
      _loginError = e.toString().replaceAll('PartnerApiException: ', '');
      _isLoggingIn = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    stopLiveOrderStream();
    NotificationBuzzerService.stopOrderBuzzer();
    _isAcceptingOrders = true;
    FirebaseMessagingService.unregisterFcmToken(token: _accessToken);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}

    _isLoggedIn = false;
    _accessToken = null;
    _cityName = null;
    _activeRestaurantId = '';
    _activeRestaurantName = 'Parindey Restaurant';
    _availableRestaurants = [];
    _categories.clear();
    _dishes.clear();
    _combos.clear();
    _orders.clear();
    _notifications.clear();
    _unreadNotificationCount = 0;
    _salesAnalytics = null;

    _hasLoadedOrdersFirstTime = false;
    _hasLoadedMenuFirstTime = false;
    _hasLoadedCombosFirstTime = false;
    _hasLoadedAnalyticsFirstTime = false;

    notifyListeners();
  }


  void setOrderStatusFilter(String status) {
    _orderStatusFilter = status;
    notifyListeners();
    fetchOrders();
  }

  void setSelectedCategoryId(String categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _loginError = null;
    notifyListeners();
  }

  // --- API Calls ---

  Future<void> fetchRestaurants() async {
    if (_activeRestaurantId.isEmpty) return;
    try {
      final exact = await _apiService.fetchRestaurantById(
        _activeRestaurantId,
        token: _accessToken,
      );
      if (exact != null && exact.id == _activeRestaurantId) {
        _availableRestaurants = [exact];
        if (exact.name.isNotEmpty) {
          _activeRestaurantName = exact.name;
        }
        _isAcceptingOrders = exact.acceptingOrders;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('key_restaurant_name', _activeRestaurantName);
          await prefs.setBool('key_accepting_orders', _isAcceptingOrders);
        } catch (_) {}
        notifyListeners();
        return;
      }

      final list = await _apiService.fetchRestaurants(token: _accessToken);
      if (list.isNotEmpty) {
        _availableRestaurants = list;
        final matches = list.where((r) => r.id == _activeRestaurantId).toList();
        if (matches.isNotEmpty) {
          final currentMatch = matches.first;
          if (currentMatch.name.isNotEmpty) {
            _activeRestaurantName = currentMatch.name;
          }
          _isAcceptingOrders = currentMatch.acceptingOrders;
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('key_restaurant_name', _activeRestaurantName);
            await prefs.setBool('key_accepting_orders', _isAcceptingOrders);
          } catch (_) {}
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshAll({bool silent = false}) async {
    if (!silent && !_hasLoadedOrdersFirstTime) {
      _isLoading = true;
      notifyListeners();
    }

    _errorMessage = null;

    await Future.wait([
      fetchCategoriesAndDishes(silent: silent),
      fetchCombos(silent: silent),
      fetchOrders(silent: silent),
      fetchSalesAnalytics(silent: silent),
      fetchNotifications(silent: silent),
      fetchAvailability(silent: true),
    ]);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchAvailability({bool silent = true}) async {
    if (_activeRestaurantId.isEmpty) return;
    try {
      final status = await _apiService.fetchRestaurantAvailability(_activeRestaurantId, token: _accessToken);
      if (_isAcceptingOrders != status) {
        _isAcceptingOrders = status;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('key_accepting_orders', _isAcceptingOrders);
        } catch (_) {}
        notifyListeners();
      }
    } catch (_) {
      if (!silent) rethrow;
    }
  }

  Future<bool> toggleAcceptingOrders(bool acceptingOrders) async {
    if (_isTogglingAvailability || _activeRestaurantId.isEmpty) return false;
    final previous = _isAcceptingOrders;
    _isTogglingAvailability = true;
    _isAcceptingOrders = acceptingOrders;
    notifyListeners();

    try {
      final updated = await _apiService.updateRestaurantAvailability(
        _activeRestaurantId,
        acceptingOrders,
        token: _accessToken,
      );
      _isAcceptingOrders = updated;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('key_accepting_orders', _isAcceptingOrders);
      } catch (_) {}
      return true;
    } catch (e) {
      _isAcceptingOrders = previous;
      _errorMessage = 'Failed to update store status: ${e.toString().replaceAll('PartnerApiException: ', '')}';
      return false;
    } finally {
      _isTogglingAvailability = false;
      notifyListeners();
    }
  }

  // --- Notifications ---
  Future<void> fetchNotifications({bool silent = false}) async {
    if (!silent && _notifications.isEmpty) {
      _isLoadingNotifications = true;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _apiService.fetchNotifications(_activeRestaurantId, token: _accessToken),
        _apiService.fetchUnreadNotificationCount(_activeRestaurantId, token: _accessToken),
      ]);

      _notifications = results[0] as List<NotificationModel>;
      _unreadNotificationCount = results[1] as int;
    } catch (_) {
    } finally {
      _isLoadingNotifications = false;
      notifyListeners();
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !_notifications[idx].read) {
      _notifications[idx] = _notifications[idx].copyWith(read: true);
      if (_unreadNotificationCount > 0) _unreadNotificationCount--;
      notifyListeners();
    }

    try {
      await _apiService.markNotificationAsRead(notificationId, token: _accessToken);
    } catch (_) {}
  }

  Future<void> markAllNotificationsAsRead() async {
    _notifications = _notifications.map((n) => n.copyWith(read: true)).toList();
    _unreadNotificationCount = 0;
    notifyListeners();

    try {
      await _apiService.markAllNotificationsAsRead(_activeRestaurantId, token: _accessToken);
    } catch (_) {}
  }

  // --- Categories & Dishes ---
  Future<void> fetchCategoriesAndDishes({bool silent = false}) async {
    if (!silent && !_hasLoadedMenuFirstTime) {
      _isLoadingMenu = true;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _apiService.fetchCategories(_activeRestaurantId, token: _accessToken),
        _apiService.fetchDishes(_activeRestaurantId, token: _accessToken),
      ]);

      _categories = results[0] as List<MenuCategory>;
      _dishes = results[1] as List<Dish>;
      _hasLoadedMenuFirstTime = true;
    } catch (e) {
      _errorMessage = 'Failed to load menu: ${e.toString()}';
    } finally {
      _isLoadingMenu = false;
      notifyListeners();
    }
  }

  // Create Category
  Future<bool> addCategory(String name, String description, int displayOrder) async {
    _isSaving = true;
    notifyListeners();
    try {
      final newCat = await _apiService.createCategory(
        _activeRestaurantId,
        name: name,
        description: description,
        displayOrder: displayOrder,
        token: _accessToken,
      );
      _categories.add(newCat);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create category: ${e.toString()}';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Update Category
  Future<bool> updateCategory(String categoryId, String name, String description, int displayOrder, bool active) async {
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _apiService.updateCategory(
        _activeRestaurantId,
        categoryId,
        name: name,
        description: description,
        displayOrder: displayOrder,
        active: active,
        token: _accessToken,
      );
      final idx = _categories.indexWhere((c) => c.id == categoryId);
      if (idx != -1) {
        _categories[idx] = updated;
      }
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update category: ${e.toString()}';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Delete Category
  Future<bool> deleteCategory(String categoryId) async {
    try {
      await _apiService.deleteCategory(_activeRestaurantId, categoryId, token: _accessToken);
      _categories.removeWhere((c) => c.id == categoryId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete category: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // Create Dish
  Future<bool> addDish({
    required String name,
    required String description,
    required String categoryId,
    required double price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    required bool isVeg,
    required bool available,
  }) async {
    _isSaving = true;
    notifyListeners();
    try {
      final createdDish = await _apiService.createDish(
        _activeRestaurantId,
        name: name,
        description: description,
        categoryId: categoryId,
        price: price,
        originalPrice: originalPrice,
        discountPercentage: discountPercentage,
        imageUrl: imageUrl,
        isVeg: isVeg,
        available: available,
        token: _accessToken,
      );

      _dishes.add(createdDish);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add dish: ${e.toString()}';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Update Dish
  Future<bool> updateDish({
    required String dishId,
    required String name,
    required String description,
    required String categoryId,
    required double price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    required bool isVeg,
    required bool available,
  }) async {
    _isSaving = true;
    notifyListeners();

    final updates = {
      'name': name,
      'description': description,
      'categoryId': categoryId,
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      if (discountPercentage != null) 'discountPercentage': discountPercentage,
      if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      'isVeg': isVeg,
      'available': available,
    };

    try {
      final updatedDish = await _apiService.updateDish(
        _activeRestaurantId,
        dishId,
        updates,
        token: _accessToken,
      );

      final index = _dishes.indexWhere((d) => d.id == dishId);
      if (index != -1) {
        _dishes[index] = updatedDish;
      }
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update dish: ${e.toString()}';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Toggle Dish Availability via PATCH endpoint
  Future<void> toggleDishAvailability(Dish dish) async {
    final updatedAvailability = !dish.available;
    final index = _dishes.indexWhere((d) => d.id == dish.id);
    if (index != -1) {
      _dishes[index] = dish.copyWith(available: updatedAvailability);
      notifyListeners();
    }

    try {
      await _apiService.updateDishAvailability(
        _activeRestaurantId,
        dish.id,
        updatedAvailability,
        token: _accessToken,
      );
    } catch (_) {
      if (index != -1) {
        _dishes[index] = dish;
        notifyListeners();
      }
    }
  }

  // Delete Dish
  Future<bool> deleteDish(String dishId) async {
    try {
      await _apiService.deleteDish(_activeRestaurantId, dishId, token: _accessToken);
      _dishes.removeWhere((d) => d.id == dishId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete dish: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // --- Combos ---
  Future<void> fetchCombos({bool silent = false}) async {
    if (!silent && !_hasLoadedCombosFirstTime) {
      _isLoadingCombos = true;
      notifyListeners();
    }

    try {
      final results = await _apiService.fetchCombos(_activeRestaurantId, token: _accessToken);
      _combos = results;
      _hasLoadedCombosFirstTime = true;
    } catch (e) {
      _errorMessage = 'Failed to fetch combos: ${e.toString()}';
    } finally {
      _isLoadingCombos = false;
      notifyListeners();
    }
  }

  Future<bool> addCombo({
    required String name,
    required String description,
    required double price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    required bool available,
    required String itemsDescription,
  }) async {
    _isSaving = true;
    notifyListeners();

    try {
      final created = await _apiService.createCombo(
        _activeRestaurantId,
        name: name,
        description: description,
        price: price,
        originalPrice: originalPrice,
        discountPercentage: discountPercentage,
        imageUrl: imageUrl,
        available: available,
        itemsDescription: itemsDescription,
        token: _accessToken,
      );
      _combos.add(created);
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add combo: ${e.toString()}';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleComboAvailability(Combo combo) async {
    final updated = !combo.available;
    final index = _combos.indexWhere((c) => c.id == combo.id);
    if (index != -1) {
      _combos[index] = combo.copyWith(available: updated);
      notifyListeners();
    }

    try {
      await _apiService.updateCombo(_activeRestaurantId, combo.id, {
        'name': combo.name,
        'price': combo.price,
        'available': updated,
        'itemsDescription': combo.itemsDescription ?? '',
      }, token: _accessToken);
    } catch (_) {
      if (index != -1) {
        _combos[index] = combo;
        notifyListeners();
      }
    }
  }

  Future<bool> deleteCombo(String comboId) async {
    try {
      await _apiService.deleteCombo(_activeRestaurantId, comboId, token: _accessToken);
      _combos.removeWhere((c) => c.id == comboId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete combo: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // --- Orders & Real-time Live Polling & SSE Stream ---
  Timer? _livePollingTimer;
  Timer? _reconnectTimer;
  StreamSubscription<Map<String, dynamic>>? _sseSubscription;
  void Function(OrderModel)? _onNewOrderCallback;

  void startLiveOrderStream(void Function(OrderModel) onNewOrder) {
    _onNewOrderCallback = onNewOrder;
    stopLiveOrderStream();

    _connectSseStream();

    // Safety Fallback: Background Polling every 10 seconds silently
    _livePollingTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      await _pollForNewOrdersAndNotifications();
    });
  }

  void _connectSseStream() {
    if (!_isLoggedIn || _activeRestaurantId.isEmpty) return;

    _sseSubscription?.cancel();
    _reconnectTimer?.cancel();

    try {
      _sseSubscription = _apiService
          .connectNotificationStream(_activeRestaurantId, token: _accessToken)
          .listen(
        (event) {
          _isSseConnected = true;
          _reconnectDelaySeconds = 2; // Reset backoff delay on successful message
          _handleSseEvent(event);
        },
        onError: (err) {
          _isSseConnected = false;
          _scheduleSseReconnect();
        },
        onDone: () {
          _isSseConnected = false;
          _scheduleSseReconnect();
        },
      );
    } catch (_) {
      _isSseConnected = false;
      _scheduleSseReconnect();
    }
  }

  void _scheduleSseReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: _reconnectDelaySeconds), () {
      if (_isLoggedIn) {
        _reconnectDelaySeconds = (_reconnectDelaySeconds * 2).clamp(2, 10);
        _connectSseStream();
      }
    });
  }

  List<OrderModel> get pendingOrders => _orders.where((o) {
        final s = o.status.toUpperCase();
        return s == 'PLACED' || s == 'NEW';
      }).toList();

  Future<OrderModel?> fetchOrderDetailsForAlert(String orderId) async {
    final existing = _orders.where((o) => o.orderId == orderId).toList();
    if (existing.isNotEmpty && existing.first.items.isNotEmpty) {
      return existing.first;
    }
    await fetchOrders(silent: true);
    final refreshed = _orders.where((o) => o.orderId == orderId).toList();
    if (refreshed.isNotEmpty) {
      return refreshed.first;
    }
    return existing.isNotEmpty ? existing.first : null;
  }

  void _handleSseEvent(Map<String, dynamic> event) async {
    final eventType = event['event']?.toString().toUpperCase() ?? 'NOTIFICATION';
    final payload = event['data'];

    if (eventType == 'MENU_UPDATED') {
      fetchCategoriesAndDishes(silent: true);
    } else if (eventType == 'COMBO_UPDATED') {
      fetchCombos(silent: true);
    } else if (eventType == 'AVAILABILITY_UPDATED') {
      if (payload is Map<String, dynamic> && payload['acceptingOrders'] is bool) {
        _isAcceptingOrders = payload['acceptingOrders'] as bool;
        notifyListeners();
      }
      fetchAvailability(silent: true);
    } else {
      // NOTIFICATION Event
      fetchNotifications(silent: true);
      fetchSalesAnalytics(silent: true);

      if (payload is Map<String, dynamic>) {
        final status = payload['status']?.toString().toUpperCase();
        if (status == 'PLACED' || status == 'NEW') {
          final targetId = payload['orderId']?.toString() ?? payload['id']?.toString() ?? '';
          await fetchOrders(silent: true);
          final matched = targetId.isNotEmpty
              ? _orders.where((o) => o.orderId == targetId).toList()
              : <OrderModel>[];
          final fullOrder = matched.isNotEmpty
              ? matched.first
              : OrderModel.fromJson(payload);
          if (_onNewOrderCallback != null) {
            _onNewOrderCallback!(fullOrder);
          }
          return;
        }
      }
      await fetchOrders(silent: true);
    }
  }

  void stopLiveOrderStream() {
    _livePollingTimer?.cancel();
    _livePollingTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _sseSubscription?.cancel();
    _sseSubscription = null;
    _isSseConnected = false;
  }

  Future<void> _pollForNewOrdersAndNotifications() async {
    if (!_isLoggedIn || _activeRestaurantId.isEmpty) return;

    try {
      final latestOrders = await _apiService.fetchOrders(_activeRestaurantId, status: _orderStatusFilter, token: _accessToken);
      final unreadCount = await _apiService.fetchUnreadNotificationCount(_activeRestaurantId, token: _accessToken);

      _unreadNotificationCount = unreadCount;

      OrderModel? newlyArrivedPending;
      for (final order in latestOrders) {
        final isNewStatus = (order.status.toUpperCase() == 'PLACED' || order.status.toUpperCase() == 'NEW');
        final existsInPrevious = _orders.any((oldO) => oldO.orderId == order.orderId);

        if (isNewStatus && !existsInPrevious) {
          newlyArrivedPending = order;
          break;
        }
      }

      _orders = latestOrders;
      _hasLoadedOrdersFirstTime = true;
      if (newlyArrivedPending != null && _onNewOrderCallback != null) {
        _onNewOrderCallback!(newlyArrivedPending);
      }
      await _syncTruePendingBuzzer(_orders);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _syncTruePendingBuzzer(List<OrderModel> currentOrders) async {
    if (_orderStatusFilter == 'ALL') {
      await NotificationBuzzerService.syncPendingOrdersBuzzer(currentOrders);
      return;
    }
    try {
      final allOrders = await _apiService.fetchOrders(_activeRestaurantId, token: _accessToken);
      await NotificationBuzzerService.syncPendingOrdersBuzzer(allOrders);
    } catch (_) {
      await NotificationBuzzerService.syncPendingOrdersBuzzer(currentOrders);
    }
  }

  Future<void> fetchOrders({bool silent = false}) async {
    if (!silent && !_hasLoadedOrdersFirstTime) {
      _isLoadingOrders = true;
      notifyListeners();
    }

    try {
      final results = await _apiService.fetchOrders(
        _activeRestaurantId,
        status: _orderStatusFilter,
        token: _accessToken,
      );
      OrderModel? newlyLoadedPending;
      for (final order in results) {
        final isNewStatus = (order.status.toUpperCase() == 'PLACED' || order.status.toUpperCase() == 'NEW');
        final existsInPrevious = _orders.any((oldO) => oldO.orderId == order.orderId);
        if (isNewStatus && !existsInPrevious) {
          newlyLoadedPending = order;
          break;
        }
      }
      _orders = results;
      _hasLoadedOrdersFirstTime = true;
      await _syncTruePendingBuzzer(_orders);
      if (newlyLoadedPending != null && _onNewOrderCallback != null) {
        _onNewOrderCallback!(newlyLoadedPending);
      }
    } catch (e) {
      _errorMessage = 'Failed to fetch orders: ${e.toString()}';
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  Future<bool> acceptOrder(String orderId, {int? prepTimeMinutes}) async {
    final idx = _orders.indexWhere((o) => o.orderId == orderId);
    final previousOrder = idx != -1 ? _orders[idx] : null;
    final effectivePrep = (prepTimeMinutes != null && prepTimeMinutes > 0) ? prepTimeMinutes : 10;

    final fallbackDeadline = DateTime.now().add(Duration(minutes: effectivePrep));
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        status: 'ACCEPTED',
        prepTimeMinutes: effectivePrep,
        prepEndsAt: fallbackDeadline,
      );
      await _syncTruePendingBuzzer(_orders);
      notifyListeners();
    }

    try {
      final updated = await _apiService.acceptOrder(
        _activeRestaurantId,
        orderId,
        prepTimeMinutes: effectivePrep,
        token: _accessToken,
      );
      if (idx != -1) {
        _orders[idx] = updated;
        await _syncTruePendingBuzzer(_orders);
        notifyListeners();
      } else {
        await fetchOrders(silent: true);
      }
      return true;
    } catch (e) {
      if (idx != -1 && previousOrder != null) {
        _orders[idx] = previousOrder;
        await _syncTruePendingBuzzer(_orders);
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> extendPrepTime(String orderId, {int additionalMinutes = 5}) async {
    final idx = _orders.indexWhere((o) => o.orderId == orderId);
    final previousOrder = idx != -1 ? _orders[idx] : null;

    if (idx != -1) {
      final currentDeadline = _orders[idx].prepEndsAt ?? DateTime.now();
      final newDeadline = currentDeadline.add(Duration(minutes: additionalMinutes));
      _orders[idx] = _orders[idx].copyWith(
        prepEndsAt: newDeadline,
        prepExtendedCount: _orders[idx].prepExtendedCount + 1,
      );
      notifyListeners();
    }

    try {
      final updated = await _apiService.extendPrepTime(_activeRestaurantId, orderId, additionalMinutes: additionalMinutes, token: _accessToken);
      if (idx != -1) {
        _orders[idx] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      if (idx != -1 && previousOrder != null) {
        _orders[idx] = previousOrder;
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> updateOrderStatus(String orderId, String nextStatus) async {
    final idx = _orders.indexWhere((o) => o.orderId == orderId);
    final previousOrder = idx != -1 ? _orders[idx] : null;

    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(status: nextStatus);
      await _syncTruePendingBuzzer(_orders);
      notifyListeners();
    }

    try {
      await _apiService.updateOrderStatus(_activeRestaurantId, orderId, nextStatus, token: _accessToken);
      if (idx == -1) {
        await fetchOrders(silent: true);
      }
      return true;
    } catch (e) {
      if (idx != -1 && previousOrder != null) {
        _orders[idx] = previousOrder;
        await _syncTruePendingBuzzer(_orders);
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> assignOrderToAdmin(String orderId) async {
    final idx = _orders.indexWhere((o) => o.orderId == orderId);
    final previousOrder = idx != -1 ? _orders[idx] : null;

    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(status: 'ASSIGNED_TO_ADMIN');
      notifyListeners();
    }

    try {
      final updated = await _apiService.assignOrderToAdmin(_activeRestaurantId, orderId, token: _accessToken);
      if (idx != -1) {
        _orders[idx] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      if (idx != -1 && previousOrder != null) {
        _orders[idx] = previousOrder;
        notifyListeners();
      }
      return false;
    }
  }

  // --- Sales Analytics ---
  Future<void> fetchSalesAnalytics({bool silent = false}) async {
    if (!silent && !_hasLoadedAnalyticsFirstTime) {
      _isLoadingAnalytics = true;
      notifyListeners();
    }

    try {
      final res = await _apiService.fetchSalesAnalytics(_activeRestaurantId, token: _accessToken);
      _salesAnalytics = res;
      if (res.restaurantName.isNotEmpty &&
          res.restaurantName != 'Partner Restaurant' &&
          _activeRestaurantName != res.restaurantName) {
        _activeRestaurantName = res.restaurantName;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('key_restaurant_name', _activeRestaurantName);
        } catch (_) {}
      }
      _hasLoadedAnalyticsFirstTime = true;
    } catch (e) {
      _errorMessage = 'Failed to fetch analytics: ${e.toString()}';
    } finally {
      _isLoadingAnalytics = false;
      notifyListeners();
    }
  }
}
