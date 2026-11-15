class RestaurantSignUpRequest {
  final String restaurantName;
  final String? description;
  final String cityId;
  final String address;
  final double latitude;
  final double longitude;
  final String? foodLicenseNumber;
  final String? imageUrl;
  final String ownerFullName;
  final String ownerPhone;
  final String? ownerEmail;

  RestaurantSignUpRequest({
    required this.restaurantName,
    this.description,
    required this.cityId,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.foodLicenseNumber,
    this.imageUrl,
    required this.ownerFullName,
    required this.ownerPhone,
    this.ownerEmail,
  });

  Map<String, dynamic> toJson() {
    return {
      'restaurantName': restaurantName,
      if (description != null && description!.isNotEmpty) 'description': description,
      'cityId': cityId,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      if (foodLicenseNumber != null && foodLicenseNumber!.isNotEmpty) 'foodLicenseNumber': foodLicenseNumber,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      'ownerFullName': ownerFullName,
      'ownerPhone': ownerPhone,
      if (ownerEmail != null && ownerEmail!.isNotEmpty) 'ownerEmail': ownerEmail,
    };
  }
}
