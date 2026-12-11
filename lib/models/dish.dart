class Dish {
  final String id;
  final String restaurantId;
  final String name;
  final String? description;
  final String categoryId;
  final String? categoryName;
  final double price;
  final double? originalPrice;
  final double? discountPercentage;
  final String? imageUrl;
  final bool isVeg;
  final bool available;
  final int ordersCount;
  final double? rating;
  final int ratingCount;

  Dish({
    required this.id,
    required this.restaurantId,
    required this.name,
    this.description,
    required this.categoryId,
    this.categoryName,
    required this.price,
    this.originalPrice,
    this.discountPercentage,
    this.imageUrl,
    this.isVeg = true,
    this.available = true,
    this.ordersCount = 0,
    this.rating,
    this.ratingCount = 0,
  });

  factory Dish.fromJson(Map<String, dynamic> json) {
    double parsedPrice = (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0;
    double? parsedOriginalPrice = (json['originalPrice'] is num)
        ? (json['originalPrice'] as num).toDouble()
        : null;
    double? parsedDiscount = (json['discountPercentage'] is num)
        ? (json['discountPercentage'] as num).toDouble()
        : null;

    // Calculate discount percentage if original price is given but discount is missing
    if (parsedDiscount == null && parsedOriginalPrice != null && parsedOriginalPrice > parsedPrice) {
      parsedDiscount = (((parsedOriginalPrice - parsedPrice) / parsedOriginalPrice) * 100).roundToDouble();
    }

    return Dish(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      categoryId: json['categoryId']?.toString() ?? '',
      categoryName: json['categoryName']?.toString(),
      price: parsedPrice,
      originalPrice: parsedOriginalPrice,
      discountPercentage: parsedDiscount,
      imageUrl: json['imageUrl']?.toString(),
      isVeg: json['isVeg'] as bool? ?? true,
      available: json['available'] as bool? ?? true,
      ordersCount: (json['ordersCount'] is num) ? (json['ordersCount'] as num).toInt() : 0,
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : null,
      ratingCount: (json['ratingCount'] is num) ? (json['ratingCount'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      if (restaurantId.isNotEmpty) 'restaurantId': restaurantId,
      'name': name,
      'description': description ?? '',
      'categoryId': categoryId,
      if (categoryName != null) 'categoryName': categoryName,
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      if (discountPercentage != null) 'discountPercentage': discountPercentage,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'isVeg': isVeg,
      'available': available,
      'ordersCount': ordersCount,
      if (rating != null) 'rating': rating,
      'ratingCount': ratingCount,
    };
  }

  Dish copyWith({
    String? id,
    String? restaurantId,
    String? name,
    String? description,
    String? categoryId,
    String? categoryName,
    double? price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    bool? isVeg,
    bool? available,
    int? ordersCount,
  }) {
    return Dish(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      discountPercentage: discountPercentage ?? this.discountPercentage,
      imageUrl: imageUrl ?? this.imageUrl,
      isVeg: isVeg ?? this.isVeg,
      available: available ?? this.available,
      ordersCount: ordersCount ?? this.ordersCount,
    );
  }
}
