class Restaurant {
  final String id;
  final String name;
  final String? address;
  final String? phone;
  final double? rating;
  final bool active;
  final bool acceptingOrders;

  Restaurant({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.rating,
    this.active = true,
    this.acceptingOrders = true,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['restaurantName']?.toString() ?? 'Unnamed Restaurant',
      address: json['address']?.toString() ?? json['location']?.toString(),
      phone: json['phone']?.toString() ?? json['contactNumber']?.toString(),
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : null,
      active: json['active'] ?? json['isOpen'] ?? true,
      acceptingOrders: json['acceptingOrders'] is bool ? json['acceptingOrders'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (rating != null) 'rating': rating,
      'active': active,
      'acceptingOrders': acceptingOrders,
    };
  }
}