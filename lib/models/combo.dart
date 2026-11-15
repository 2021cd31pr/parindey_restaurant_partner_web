class Combo {
  final String id;
  final String? restaurantId;
  final String name;
  final String? description;
  final double price;
  final double? originalPrice;
  final double? discountPercentage;
  final String? imageUrl;
  final bool available;
  final String? itemsDescription;

  Combo({
    required this.id,
    this.restaurantId,
    required this.name,
    this.description,
    required this.price,
    this.originalPrice,
    this.discountPercentage,
    this.imageUrl,
    this.available = true,
    this.itemsDescription,
  });

  factory Combo.fromJson(Map<String, dynamic> json) {
    double parsedPrice = (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0;
    double? parsedOriginal = (json['originalPrice'] is num)
        ? (json['originalPrice'] as num).toDouble()
        : null;
    double? parsedDiscount = (json['discountPercentage'] is num)
        ? (json['discountPercentage'] as num).toDouble()
        : null;

    if (parsedDiscount == null && parsedOriginal != null && parsedOriginal > parsedPrice) {
      parsedDiscount = (((parsedOriginal - parsedPrice) / parsedOriginal) * 100).roundToDouble();
    }

    return Combo(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: parsedPrice,
      originalPrice: parsedOriginal,
      discountPercentage: parsedDiscount,
      imageUrl: json['imageUrl']?.toString(),
      available: json['available'] as bool? ?? true,
      itemsDescription: json['itemsDescription']?.toString() ?? json['items']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      if (restaurantId != null) 'restaurantId': restaurantId,
      'name': name,
      'description': description ?? '',
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      if (discountPercentage != null) 'discountPercentage': discountPercentage,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'available': available,
      'itemsDescription': itemsDescription ?? '',
    };
  }

  Combo copyWith({
    String? id,
    String? restaurantId,
    String? name,
    String? description,
    double? price,
    double? originalPrice,
    double? discountPercentage,
    String? imageUrl,
    bool? available,
    String? itemsDescription,
  }) {
    return Combo(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      discountPercentage: discountPercentage ?? this.discountPercentage,
      imageUrl: imageUrl ?? this.imageUrl,
      available: available ?? this.available,
      itemsDescription: itemsDescription ?? this.itemsDescription,
    );
  }
}
