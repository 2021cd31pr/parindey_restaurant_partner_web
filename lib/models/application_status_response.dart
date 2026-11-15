class ApplicationStatusResponse {
  final String? id;
  final String restaurantName;
  final String status; // PENDING, APPROVED, REJECTED
  final String? ownerFullName;
  final String? ownerPhone;
  final String? assignedUsername;
  final String? adminNotes;
  final String? createdAt;

  ApplicationStatusResponse({
    this.id,
    required this.restaurantName,
    required this.status,
    this.ownerFullName,
    this.ownerPhone,
    this.assignedUsername,
    this.adminNotes,
    this.createdAt,
  });

  factory ApplicationStatusResponse.fromJson(Map<String, dynamic> json) {
    return ApplicationStatusResponse(
      id: json['id']?.toString(),
      restaurantName: json['restaurantName']?.toString() ?? json['name']?.toString() ?? 'Restaurant',
      status: json['status']?.toString().toUpperCase() ?? 'PENDING',
      ownerFullName: json['ownerFullName']?.toString(),
      ownerPhone: json['ownerPhone']?.toString(),
      assignedUsername: json['assignedUsername']?.toString() ?? json['username']?.toString(),
      adminNotes: json['adminNotes']?.toString() ?? json['rejectionReason']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'restaurantName': restaurantName,
      'status': status,
      if (ownerFullName != null) 'ownerFullName': ownerFullName,
      if (ownerPhone != null) 'ownerPhone': ownerPhone,
      if (assignedUsername != null) 'assignedUsername': assignedUsername,
      if (adminNotes != null) 'adminNotes': adminNotes,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }
}
