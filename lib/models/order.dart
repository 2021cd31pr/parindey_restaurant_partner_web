class OrderItem {
  final String? id;
  final String dishName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  OrderItem({
    this.id,
    required this.dishName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    double unitP = (json['unitPrice'] is num)
        ? (json['unitPrice'] as num).toDouble()
        : ((json['price'] is num) ? (json['price'] as num).toDouble() : 0.0);
    int qty = (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1;
    double subT = (json['subtotal'] is num)
        ? (json['subtotal'] as num).toDouble()
        : (unitP * qty);

    return OrderItem(
      id: json['id']?.toString(),
      dishName: json['dishName']?.toString() ?? json['name']?.toString() ?? 'Item',
      quantity: qty,
      unitPrice: unitP,
      subtotal: subT,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'dishName': dishName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'subtotal': subtotal,
    };
  }
}

class OrderModel {
  final String orderId;
  final String customerName;
  final String? customerPhone;
  final String? deliveryAddress;
  final double totalAmount;
  final String status;
  final String? paymentMethod;
  final String? paymentStatus;
  final String? createdAt;
  final String? deliveryPartnerId;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final int prepTimeMinutes;
  final DateTime? prepEndsAt;
  final int prepExtendedCount;
  final int? remainingPrepSeconds;
  final List<OrderItem> items;

  OrderModel({
    required this.orderId,
    required this.customerName,
    this.customerPhone,
    this.deliveryAddress,
    required this.totalAmount,
    required this.status,
    this.paymentMethod,
    this.paymentStatus,
    this.createdAt,
    this.deliveryPartnerId,
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
    this.prepTimeMinutes = 10,
    this.prepEndsAt,
    this.prepExtendedCount = 0,
    this.remainingPrepSeconds,
    required this.items,
  });

  DateTime? get prepDeadline => prepEndsAt;
  int get prepExtensionsCount => prepExtendedCount;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    var rawItems = json['items'];
    List<OrderItem> itemList = [];
    if (rawItems is List) {
      itemList = rawItems.map((e) => OrderItem.fromJson(e as Map<String, dynamic>)).toList();
    }

    DateTime? parsedEndsAt;
    final endsAtRaw = json['prepEndsAt'] ?? json['prep_ends_at'] ?? json['prepDeadline'] ?? json['prep_deadline'];
    if (endsAtRaw != null && endsAtRaw.toString().isNotEmpty) {
      parsedEndsAt = DateTime.tryParse(endsAtRaw.toString());
    }

    final extCount = (json['prepExtendedCount'] is num)
        ? (json['prepExtendedCount'] as num).toInt()
        : ((json['prep_extended_count'] is num)
            ? (json['prep_extended_count'] as num).toInt()
            : ((json['prepExtensionsCount'] is num)
                ? (json['prepExtensionsCount'] as num).toInt()
                : 0));

    final remSecs = (json['remainingPrepSeconds'] is num)
        ? (json['remainingPrepSeconds'] as num).toInt()
        : ((json['remaining_prep_seconds'] is num) ? (json['remaining_prep_seconds'] as num).toInt() : null);

    return OrderModel(
      orderId: json['orderId']?.toString() ?? json['id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Guest Customer',
      customerPhone: json['customerPhone']?.toString(),
      deliveryAddress: json['deliveryAddress']?.toString() ?? json['address']?.toString(),
      totalAmount: (json['totalAmount'] is num)
          ? (json['totalAmount'] as num).toDouble()
          : ((json['total'] is num) ? (json['total'] as num).toDouble() : 0.0),
      status: json['status']?.toString().toUpperCase() ?? 'PLACED',
      paymentMethod: json['paymentMethod']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
      deliveryPartnerId: json['deliveryPartnerId']?.toString() ?? json['deliveryBoyId']?.toString(),
      deliveryPartnerName: json['deliveryPartnerName']?.toString() ?? json['deliveryBoyName']?.toString() ?? json['riderName']?.toString(),
      deliveryPartnerPhone: json['deliveryPartnerPhone']?.toString() ?? json['deliveryBoyPhone']?.toString() ?? json['riderPhone']?.toString(),
      prepTimeMinutes: (json['prepTimeMinutes'] is num) ? (json['prepTimeMinutes'] as num).toInt() : 10,
      prepEndsAt: parsedEndsAt,
      prepExtendedCount: extCount,
      remainingPrepSeconds: remSecs,
      items: itemList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'customerName': customerName,
      if (customerPhone != null) 'customerPhone': customerPhone,
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
      'totalAmount': totalAmount,
      'status': status,
      if (paymentMethod != null) 'paymentMethod': paymentMethod,
      if (paymentStatus != null) 'paymentStatus': paymentStatus,
      if (createdAt != null) 'createdAt': createdAt,
      if (deliveryPartnerId != null) 'deliveryPartnerId': deliveryPartnerId,
      if (deliveryPartnerName != null) 'deliveryPartnerName': deliveryPartnerName,
      if (deliveryPartnerPhone != null) 'deliveryPartnerPhone': deliveryPartnerPhone,
      'prepTimeMinutes': prepTimeMinutes,
      if (prepEndsAt != null) 'prepEndsAt': prepEndsAt!.toUtc().toIso8601String(),
      'prepExtendedCount': prepExtendedCount,
      if (remainingPrepSeconds != null) 'remainingPrepSeconds': remainingPrepSeconds,
      'items': items.map((i) => i.toJson()).toList(),
    };
  }

  OrderModel copyWith({
    String? orderId,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    double? totalAmount,
    String? status,
    String? paymentMethod,
    String? paymentStatus,
    String? createdAt,
    String? deliveryPartnerId,
    String? deliveryPartnerName,
    String? deliveryPartnerPhone,
    int? prepTimeMinutes,
    DateTime? prepEndsAt,
    int? prepExtendedCount,
    int? remainingPrepSeconds,
    List<OrderItem>? items,
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      createdAt: createdAt ?? this.createdAt,
      deliveryPartnerId: deliveryPartnerId ?? this.deliveryPartnerId,
      deliveryPartnerName: deliveryPartnerName ?? this.deliveryPartnerName,
      deliveryPartnerPhone: deliveryPartnerPhone ?? this.deliveryPartnerPhone,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      prepEndsAt: prepEndsAt ?? this.prepEndsAt,
      prepExtendedCount: prepExtendedCount ?? this.prepExtendedCount,
      remainingPrepSeconds: remainingPrepSeconds ?? this.remainingPrepSeconds,
      items: items ?? this.items,
    );
  }
}
