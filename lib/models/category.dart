class MenuCategory {
  final String id;
  final String restaurantId;
  final String name;
  final String? description;
  final int displayOrder;
  final bool active;

  MenuCategory({
    required this.id,
    required this.restaurantId,
    required this.name,
    this.description,
    this.displayOrder = 1,
    this.active = true,
  });

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    return MenuCategory(
      id: json['id']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Uncategorized',
      description: json['description']?.toString(),
      displayOrder: (json['displayOrder'] is num) ? (json['displayOrder'] as num).toInt() : 1,
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      if (restaurantId.isNotEmpty) 'restaurantId': restaurantId,
      'name': name,
      'description': description ?? '',
      'displayOrder': displayOrder,
      'active': active,
    };
  }

  MenuCategory copyWith({
    String? id,
    String? restaurantId,
    String? name,
    String? description,
    int? displayOrder,
    bool? active,
  }) {
    return MenuCategory(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      name: name ?? this.name,
      description: description ?? this.description,
      displayOrder: displayOrder ?? this.displayOrder,
      active: active ?? this.active,
    );
  }
}
