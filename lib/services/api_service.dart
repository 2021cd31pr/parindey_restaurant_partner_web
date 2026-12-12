import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import '../models/restaurant.dart';
import '../models/category.dart';
import '../models/dish.dart';
import '../models/combo.dart';
import '../models/order.dart';
import '../models/sales_analytics.dart';
import '../models/city.dart';
import '../models/restaurant_signup_request.dart';
import '../models/application_status_response.dart';
import '../models/notification_model.dart';

class PartnerApiException implements Exception {
  final String message;
  final int? statusCode;

  PartnerApiException(this.message, {this.statusCode});

  @override
  String toString() => 'PartnerApiException: $message (code: ${statusCode ?? 'N/A'})';
}

class PartnerApiService {
  static const String baseUrl = 'https://parindey-production.up.railway.app';
  static const Duration timeoutDuration = Duration(seconds: 45);

  // Persistent HTTP Client for TCP Connection Reuse (Keep-Alive)
  final http.Client _client = http.Client();

  Map<String, String> _getHeaders({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  dynamic _processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(response.body);
      } catch (e) {
        return response.body;
      }
    } else {
      String errorMsg = 'HTTP Request failed with status code ${response.statusCode}';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded.containsKey('message')) {
          errorMsg = decoded['message'].toString();
        } else if (decoded is Map && decoded.containsKey('error')) {
          errorMsg = decoded['error'].toString();
        }
      } catch (_) {}

      if (response.statusCode == 401) {
        errorMsg = 'Invalid username or password.';
      } else if (response.statusCode == 500 || errorMsg.contains('No static resource')) {
        errorMsg = 'Server is updating. Please retry in a few seconds.';
      }

      throw PartnerApiException(errorMsg, statusCode: response.statusCode);
    }
  }

  Future<void> sendOwnerOtp(String phone) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/v1/partner/send-otp'),
      headers: headers,
      body: jsonEncode({'phone': phone}),
    ).timeout(timeoutDuration);
    _processResponse(response);
  }

  // --- Auth Login ---
  Future<Map<String, dynamic>> login({
    required String phone,
    required String otp,
  }) async {
    final url = '$baseUrl/api/v1/partner/login';
    final body = jsonEncode({
      'phone': phone,
      'otp': otp,
    });

    try {
      final response = await _client
          .post(Uri.parse(url), headers: headers, body: body)
          .timeout(timeoutDuration);

      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw PartnerApiException('Unexpected login response from server');
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Login failed: ${e.toString()}');
    }
  }

  // --- Upload Image ---
  Future<String> uploadImage(
    Uint8List bytes, {
    String filename = 'upload.jpg',
    String? token,
  }) async {
    final url = '$baseUrl/api/v1/upload/image';
    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

      final streamedResponse = await request.send().timeout(timeoutDuration);
      final response = await http.Response.fromStream(streamedResponse);
      final data = _processResponse(response);

      if (data is Map<String, dynamic>) {
        final uploaded = data['fullUrl'] ?? data['url'] ?? data['imageUrl'];
        if (uploaded != null && uploaded.toString().isNotEmpty) {
          return uploaded.toString();
        }
      }
      throw PartnerApiException('Server did not return an image URL.');
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Image upload failed: ${e.toString()}');
    }
  }

  // --- Fetch Cities Dropdown ---
  Future<List<City>> fetchCities({String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/cities',
      '$baseUrl/api/cities',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data is List) {
            return data.map((json) => City.fromJson(json as Map<String, dynamic>)).toList();
          }
        }
      } catch (_) {}
    }

    return [
      City(id: 'aec9b667-4f70-4e11-8551-231d6e1879d8', name: 'Indore', state: 'Madhya Pradesh'),
      City(id: 'c15e311d-4ef4-4622-bd41-e826a61a5e6d', name: 'Udaipur', state: 'Rajasthan'),
    ];
  }

  // --- Submit Restaurant Sign-Up Application ---
  Future<ApplicationStatusResponse> submitRestaurantSignUp(RestaurantSignUpRequest request) async {
    final url = '$baseUrl/api/v1/partner/signup';
    final body = jsonEncode(request.toJson());

    try {
      final response = await _client
          .post(Uri.parse(url), headers: headers, body: body)
          .timeout(timeoutDuration);

      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return ApplicationStatusResponse.fromJson(data);
      }
      return ApplicationStatusResponse(
        restaurantName: request.restaurantName,
        status: 'PENDING',
        ownerFullName: request.ownerFullName,
        ownerPhone: request.ownerPhone,
        createdAt: DateTime.now().toIso8601String(),
      );
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to submit application: ${e.toString()}');
    }
  }

  // --- Check Application Status ---
  Future<ApplicationStatusResponse> checkApplicationStatus(String phone) async {
    final cleanPhone = phone.trim();
    final url = '$baseUrl/api/v1/partner/application-status?phone=$cleanPhone';

    try {
      final response = await _client
          .get(Uri.parse(url), headers: headers)
          .timeout(timeoutDuration);

      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return ApplicationStatusResponse.fromJson(data);
      }
      return ApplicationStatusResponse(
        restaurantName: 'Partner Restaurant',
        status: 'PENDING',
        ownerPhone: cleanPhone,
      );
    } catch (e) {
      return ApplicationStatusResponse(
        restaurantName: 'Partner Restaurant',
        status: 'PENDING',
        ownerPhone: cleanPhone,
      );
    }
  }

  // --- Restaurants ---
  Future<List<Restaurant>> fetchRestaurants({String? token}) async {
    final endpoints = [
      '$baseUrl/api/restaurants',
      '$baseUrl/api/v1/restaurants',
      '$baseUrl/api/v1/partner/restaurants',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data is List) {
            return data.map((json) => Restaurant.fromJson(json)).toList();
          }
        }
      } catch (_) {}
    }

    return [];
  }

  Future<Restaurant?> fetchRestaurantById(String restaurantId, {String? token}) async {
    if (restaurantId.trim().isEmpty) return null;
    final endpoints = [
      '$baseUrl/api/restaurants/$restaurantId',
      '$baseUrl/api/v1/restaurants/$restaurantId',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            return Restaurant.fromJson(data);
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Future<bool> fetchRestaurantAvailability(String restaurantId, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/availability';
    final response = await _client
        .get(Uri.parse(url), headers: _getHeaders(token: token))
        .timeout(timeoutDuration);
    final data = _processResponse(response);
    if (data is Map<String, dynamic>) {
      return data['acceptingOrders'] is bool ? data['acceptingOrders'] as bool : true;
    }
    return true;
  }

  Future<bool> updateRestaurantAvailability(String restaurantId, bool acceptingOrders, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/availability';
    final response = await _client
        .patch(
          Uri.parse(url),
          headers: _getHeaders(token: token),
          body: jsonEncode({'acceptingOrders': acceptingOrders}),
        )
        .timeout(timeoutDuration);
    final data = _processResponse(response);
    if (data is Map<String, dynamic> && data['acceptingOrders'] is bool) {
      return data['acceptingOrders'] as bool;
    }
    return acceptingOrders;
  }

  // --- Categories ---
  Future<List<MenuCategory>> fetchCategories(String restaurantId, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/categories',
      '$baseUrl/api/v1/restaurants/$restaurantId/categories',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is List) {
          return data.map((e) => MenuCategory.fromJson(e as Map<String, dynamic>)).toList();
        }
      } catch (_) {}
    }

    return [];
  }

  Future<MenuCategory> createCategory(String restaurantId, {
    required String name,
    required String description,
    required int displayOrder,
    String? token,
  }) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/categories';
    final body = jsonEncode({
      'name': name,
      'description': description,
      'displayOrder': displayOrder,
    });

    try {
      final response = await _client
          .post(Uri.parse(url), headers: _getHeaders(token: token), body: body)
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return MenuCategory.fromJson(data);
      }
      return MenuCategory(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        restaurantId: restaurantId,
        name: name,
        description: description,
        displayOrder: displayOrder,
      );
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to create category: ${e.toString()}');
    }
  }

  Future<MenuCategory> updateCategory(
    String restaurantId,
    String categoryId, {
    required String name,
    required String description,
    required int displayOrder,
    bool active = true,
    String? token,
  }) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/categories/$categoryId';
    final body = jsonEncode({
      'name': name,
      'description': description,
      'displayOrder': displayOrder,
      'active': active,
    });

    try {
      final response = await _client
          .put(Uri.parse(url), headers: _getHeaders(token: token), body: body)
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return MenuCategory.fromJson(data);
      }
      return MenuCategory(
        id: categoryId,
        restaurantId: restaurantId,
        name: name,
        description: description,
        displayOrder: displayOrder,
        active: active,
      );
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to update category: ${e.toString()}');
    }
  }

  Future<void> deleteCategory(String restaurantId, String categoryId, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/categories/$categoryId';
    try {
      final response = await _client
          .delete(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      _processResponse(response);
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to delete category: ${e.toString()}');
    }
  }

  // --- Dishes ---
  Future<List<Dish>> fetchDishes(String restaurantId, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/dishes',
      '$baseUrl/api/v1/restaurants/$restaurantId/dishes',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is List) {
          return data.map((e) => Dish.fromJson(e as Map<String, dynamic>)).toList();
        }
      } catch (_) {}
    }

    return [];
  }

  Future<Dish> createDish(String restaurantId, {
    required String name,
    required String description,
    required String categoryId,
    required double price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    required bool isVeg,
    required bool available,
    String? token,
  }) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/dishes',
      '$baseUrl/api/v1/restaurant/$restaurantId/dishes',
    ];

    final payload = {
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

    for (final url in endpoints) {
      try {
        final response = await _client
            .post(Uri.parse(url), headers: _getHeaders(token: token), body: jsonEncode(payload))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return Dish.fromJson(data);
        }
      } catch (_) {}
    }

    return Dish.fromJson({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'restaurantId': restaurantId,
      ...payload,
    });
  }

  Future<Dish> updateDish(String restaurantId, String dishId, Map<String, dynamic> updates, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/dishes/$dishId',
      '$baseUrl/api/v1/restaurant/$restaurantId/dishes/$dishId',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .put(Uri.parse(url), headers: _getHeaders(token: token), body: jsonEncode(updates))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return Dish.fromJson(data);
        }
      } catch (_) {}
    }

    return Dish.fromJson({'id': dishId, 'restaurantId': restaurantId, ...updates});
  }

  Future<void> updateDishAvailability(String restaurantId, String dishId, bool available, {String? token}) async {
    final patchUrl = '$baseUrl/api/v1/restaurants/$restaurantId/dishes/$dishId/availability?available=$available';
    try {
      final response = await _client
          .patch(Uri.parse(patchUrl), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      _processResponse(response);
    } catch (_) {
      // Fallback PUT update
      await updateDish(restaurantId, dishId, {'available': available}, token: token);
    }
  }

  Future<void> deleteDish(String restaurantId, String dishId, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/dishes/$dishId';
    try {
      final response = await _client
          .delete(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      _processResponse(response);
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to delete dish: ${e.toString()}');
    }
  }

  // --- Combos & Deals ---
  Future<List<Combo>> fetchCombos(String restaurantId, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/combos';
    try {
      final response = await _client
          .get(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is List) {
        return data.map((e) => Combo.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to fetch combos: ${e.toString()}');
    }
  }

  Future<Combo> createCombo(String restaurantId, {
    required String name,
    required String description,
    required double price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    required bool available,
    required String itemsDescription,
    String? token,
  }) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/combos';
    final payload = {
      'name': name,
      'description': description,
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      if (discountPercentage != null) 'discountPercentage': discountPercentage,
      if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      'available': available,
      'itemsDescription': itemsDescription,
    };

    try {
      final response = await _client
          .post(Uri.parse(url), headers: _getHeaders(token: token), body: jsonEncode(payload))
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return Combo.fromJson(data);
      }
      return Combo.fromJson({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'restaurantId': restaurantId,
        ...payload,
      });
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to create combo: ${e.toString()}');
    }
  }

  Future<Combo> updateCombo(String restaurantId, String comboId, Map<String, dynamic> updates, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/combos/$comboId';
    try {
      final response = await _client
          .put(Uri.parse(url), headers: _getHeaders(token: token), body: jsonEncode(updates))
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is Map<String, dynamic>) {
        return Combo.fromJson(data);
      }
      return Combo.fromJson({'id': comboId, 'restaurantId': restaurantId, ...updates});
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to update combo: ${e.toString()}');
    }
  }

  Future<void> deleteCombo(String restaurantId, String comboId, {String? token}) async {
    final url = '$baseUrl/api/v1/partner/restaurants/$restaurantId/combos/$comboId';
    try {
      final response = await _client
          .delete(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      _processResponse(response);
    } catch (e) {
      if (e is PartnerApiException) rethrow;
      throw PartnerApiException('Failed to delete combo: ${e.toString()}');
    }
  }

  // --- Orders ---
  Future<List<OrderModel>> fetchOrders(String restaurantId, {String? status, String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/orders',
      '$baseUrl/api/v1/restaurant/$restaurantId/orders',
    ];

    for (var url in endpoints) {
      if (status != null && status.isNotEmpty && status != 'ALL') {
        url += '?status=$status';
      }

      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is List) {
          return data.map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
        }
      } catch (_) {}
    }

    return [];
  }

  Future<OrderModel> acceptOrder(String restaurantId, String orderId, {int? prepTimeMinutes, String? token}) async {
    final query = (prepTimeMinutes != null && prepTimeMinutes > 0)
        ? '?prepTimeMinutes=$prepTimeMinutes'
        : '';
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/orders/$orderId/accept$query',
      '$baseUrl/api/v1/restaurant/$restaurantId/orders/$orderId/accept$query',
    ];
    final body = (prepTimeMinutes != null && prepTimeMinutes > 0)
        ? jsonEncode({'prepTimeMinutes': prepTimeMinutes})
        : null;

    for (final url in endpoints) {
      try {
        final response = await _client
            .post(Uri.parse(url), headers: _getHeaders(token: token), body: body)
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
      } catch (_) {}
    }

    final effectivePrep = (prepTimeMinutes != null && prepTimeMinutes > 0) ? prepTimeMinutes : 10;
    final fallbackDeadline = DateTime.now().add(Duration(minutes: effectivePrep));
    return OrderModel(
      orderId: orderId,
      customerName: 'Customer',
      totalAmount: 0.0,
      status: 'ACCEPTED',
      prepTimeMinutes: effectivePrep,
      prepEndsAt: fallbackDeadline,
      items: [],
    );
  }

  Future<OrderModel> extendPrepTime(String restaurantId, String orderId, {int additionalMinutes = 5, String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/orders/$orderId/extend-prep-time',
      '$baseUrl/api/v1/restaurant/$restaurantId/orders/$orderId/extend-prep-time',
    ];
    final body = jsonEncode({'additionalMinutes': additionalMinutes});

    for (final url in endpoints) {
      try {
        final response = await _client
            .post(Uri.parse(url), headers: _getHeaders(token: token), body: body)
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
      } catch (_) {}
    }

    final fallbackDeadline = DateTime.now().add(Duration(minutes: additionalMinutes));
    return OrderModel(
      orderId: orderId,
      customerName: 'Customer',
      totalAmount: 0.0,
      status: 'ACCEPTED',
      prepTimeMinutes: 15,
      prepEndsAt: fallbackDeadline,
      items: [],
    );
  }

  Future<OrderModel> updateOrderStatus(String restaurantId, String orderId, String newStatus, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/orders/$orderId/status',
      '$baseUrl/api/v1/restaurant/$restaurantId/orders/$orderId/status',
    ];
    final body = jsonEncode({'status': newStatus});

    for (final url in endpoints) {
      try {
        final response = await _client
            .patch(Uri.parse(url), headers: _getHeaders(token: token), body: body)
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
      } catch (_) {}
    }

    return OrderModel(
      orderId: orderId,
      customerName: 'Customer',
      totalAmount: 0.0,
      status: newStatus,
      items: [],
    );
  }

  Future<OrderModel> assignOrderToAdmin(String restaurantId, String orderId, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/orders/$orderId/assign-to-admin',
      '$baseUrl/api/v1/restaurant/$restaurantId/orders/$orderId/assign-to-admin',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .patch(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
      } catch (_) {}
    }

    return OrderModel(
      orderId: orderId,
      customerName: 'Customer',
      totalAmount: 0.0,
      status: 'ASSIGNED_TO_ADMIN',
      items: [],
    );
  }

  // --- Notifications & SSE Stream ---
  Stream<Map<String, dynamic>> connectNotificationStream(String restaurantId, {String? token}) async* {
    final url = '$baseUrl/api/v1/notifications/stream?recipientType=RESTAURANT&recipientId=$restaurantId';
    try {
      final request = http.Request('GET', Uri.parse(url));
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';

      final response = await _client.send(request);
      if (response.statusCode == 200) {
        String currentEvent = 'NOTIFICATION';

        await for (final line in response.stream.toStringStream().transform(const LineSplitter())) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) continue;

          if (trimmed.startsWith('event:')) {
            currentEvent = trimmed.substring(6).trim().toUpperCase();
            continue;
          }

          if (trimmed.startsWith('data:')) {
            final dataStr = trimmed.substring(5).trim();
            if (dataStr.isEmpty || dataStr == 'ping' || dataStr == 'init' || currentEvent == 'PING' || currentEvent == 'INIT') {
              continue; // Ignore heartbeat PING / INIT keep-alive
            }

            try {
              final decoded = jsonDecode(dataStr);
              if (decoded is Map<String, dynamic>) {
                yield {
                  'event': currentEvent,
                  'data': decoded,
                };
              }
            } catch (_) {
              yield {
                'event': currentEvent,
                'data': {'message': dataStr},
              };
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<int> fetchUnreadNotificationCount(String restaurantId, {String? token}) async {
    final url = '$baseUrl/api/v1/notifications/unread-count?recipientType=RESTAURANT&recipientId=$restaurantId';
    try {
      final response = await _client
          .get(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is Map<String, dynamic> && data.containsKey('unreadCount')) {
        return (data['unreadCount'] is num) ? (data['unreadCount'] as num).toInt() : 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  Future<List<NotificationModel>> fetchNotifications(String restaurantId, {String? token}) async {
    final url = '$baseUrl/api/v1/notifications?recipientType=RESTAURANT&recipientId=$restaurantId';
    try {
      final response = await _client
          .get(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
      final data = _processResponse(response);
      if (data is List) {
        return data.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> markNotificationAsRead(String notificationId, {String? token}) async {
    final url = '$baseUrl/api/v1/notifications/$notificationId/read';
    try {
      await _client
          .patch(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
    } catch (_) {}
  }

  Future<void> markAllNotificationsAsRead(String restaurantId, {String? token}) async {
    final url = '$baseUrl/api/v1/notifications/mark-all-read?recipientType=RESTAURANT&recipientId=$restaurantId';
    try {
      await _client
          .patch(Uri.parse(url), headers: _getHeaders(token: token))
          .timeout(timeoutDuration);
    } catch (_) {}
  }

  // --- Sales Analytics ---
  Future<SalesAnalytics> fetchSalesAnalytics(String restaurantId, {String? token}) async {
    final endpoints = [
      '$baseUrl/api/v1/partner/restaurants/$restaurantId/sales-history',
      '$baseUrl/api/v1/restaurant/$restaurantId/sales-history',
    ];

    for (final url in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(url), headers: _getHeaders(token: token))
            .timeout(timeoutDuration);
        final data = _processResponse(response);
        if (data is Map<String, dynamic>) {
          return SalesAnalytics.fromJson(data);
        }
      } catch (_) {}
    }

    return SalesAnalytics(
      restaurantName: 'Partner Restaurant',
      dailySales: 0.0,
      weeklySales: 0.0,
      monthlySales: 0.0,
      totalRevenue: 0.0,
      rating: 4.5,
      ratingCount: 0,
      topDishes: [],
    );
  }
}
