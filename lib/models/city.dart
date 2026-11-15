class City {
  final String id;
  final String name;
  final String? state;
  final bool active;

  City({
    required this.id,
    required this.name,
    this.state,
    this.active = true,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'City',
      state: json['state']?.toString(),
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      if (state != null) 'state': state,
      'active': active,
    };
  }
}
