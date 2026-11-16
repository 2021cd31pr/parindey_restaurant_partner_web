class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String recipientType;
  final String recipientId;
  final bool read;
  final String? createdAt;
  final String? orderId;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    this.recipientType = 'RESTAURANT',
    required this.recipientId,
    this.read = false,
    this.createdAt,
    this.orderId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? json['notificationId']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title']?.toString() ?? json['event']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? json['description']?.toString() ?? json['body']?.toString() ?? 'New update received',
      recipientType: json['recipientType']?.toString() ?? 'RESTAURANT',
      recipientId: json['recipientId']?.toString() ?? '',
      read: json['read'] as bool? ?? json['isRead'] as bool? ?? false,
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? json['timestamp']?.toString(),
      orderId: json['orderId']?.toString() ?? json['order_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'recipientType': recipientType,
      'recipientId': recipientId,
      'read': read,
      if (createdAt != null) 'createdAt': createdAt,
      if (orderId != null) 'orderId': orderId,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? recipientType,
    String? recipientId,
    bool? read,
    String? createdAt,
    String? orderId,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      recipientType: recipientType ?? this.recipientType,
      recipientId: recipientId ?? this.recipientId,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
      orderId: orderId ?? this.orderId,
    );
  }
}
