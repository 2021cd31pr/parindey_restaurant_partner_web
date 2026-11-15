class TopDish {
  final String dishName;
  final int ordersCount;
  final double price;

  TopDish({
    required this.dishName,
    required this.ordersCount,
    required this.price,
  });

  factory TopDish.fromJson(Map<String, dynamic> json) {
    return TopDish(
      dishName: json['dishName']?.toString() ?? json['name']?.toString() ?? '',
      ordersCount: (json['ordersCount'] is num) ? (json['ordersCount'] as num).toInt() : 0,
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dishName': dishName,
      'ordersCount': ordersCount,
      'price': price,
    };
  }
}

class SalesAnalytics {
  final String restaurantName;
  final double dailySales;
  final double weeklySales;
  final double monthlySales;
  final double totalRevenue;
  final double rating;
  final int ratingCount;
  final List<TopDish> topDishes;

  SalesAnalytics({
    required this.restaurantName,
    required this.dailySales,
    required this.weeklySales,
    required this.monthlySales,
    required this.totalRevenue,
    required this.rating,
    required this.ratingCount,
    required this.topDishes,
  });

  factory SalesAnalytics.fromJson(Map<String, dynamic> json) {
    var rawTopDishes = json['topDishes'];
    List<TopDish> list = [];
    if (rawTopDishes is List) {
      list = rawTopDishes.map((e) => TopDish.fromJson(e as Map<String, dynamic>)).toList();
    }

    return SalesAnalytics(
      restaurantName: json['restaurantName']?.toString() ?? 'Partner Restaurant',
      dailySales: (json['dailySales'] is num) ? (json['dailySales'] as num).toDouble() : 0.0,
      weeklySales: (json['weeklySales'] is num) ? (json['weeklySales'] as num).toDouble() : 0.0,
      monthlySales: (json['monthlySales'] is num) ? (json['monthlySales'] as num).toDouble() : 0.0,
      totalRevenue: (json['totalRevenue'] is num) ? (json['totalRevenue'] as num).toDouble() : 0.0,
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : 0.0,
      ratingCount: (json['ratingCount'] is num) ? (json['ratingCount'] as num).toInt() : 0,
      topDishes: list,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurantName': restaurantName,
      'dailySales': dailySales,
      'weeklySales': weeklySales,
      'monthlySales': monthlySales,
      'totalRevenue': totalRevenue,
      'rating': rating,
      'ratingCount': ratingCount,
      'topDishes': topDishes.map((e) => e.toJson()).toList(),
    };
  }
}
