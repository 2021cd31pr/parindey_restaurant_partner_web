class AuthResponse {
  final String restaurantId;
  final String restaurantName;
  final String? cityName;
  final String? accessToken;
  final String? refreshToken;
  final bool acceptingOrders;

  AuthResponse({
    required this.restaurantId,
    required this.restaurantName,
    this.cityName,
    this.accessToken,
    this.refreshToken,
    this.acceptingOrders = true,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? 'Partner Restaurant',
      cityName: json['cityName']?.toString(),
      accessToken: json['accessToken']?.toString() ?? json['token']?.toString(),
      refreshToken: json['refreshToken']?.toString(),
      acceptingOrders: json['acceptingOrders'] is bool ? json['acceptingOrders'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      if (cityName != null) 'cityName': cityName,
      if (accessToken != null) 'accessToken': accessToken,
      if (refreshToken != null) 'refreshToken': refreshToken,
      'acceptingOrders': acceptingOrders,
    };
  }
}