class DiscountType {
  DiscountType._();
  static const String fixed = 'fixed';
  static const String percentage = 'percentage';
}

class PromotionModel {
  final int? id;
  final String code;
  final String title;
  final String? description;
  final String discountType; // 'fixed' | 'percentage'
  final int discountValue; // VND or percentage
  final int minOrderValue;
  final int? maxDiscount;
  final String startAt;
  final String endAt;
  final int? usageLimit;
  final int usedCount;
  final String status;

  const PromotionModel({
    this.id,
    required this.code,
    required this.title,
    this.description,
    required this.discountType,
    required this.discountValue,
    this.minOrderValue = 0,
    this.maxDiscount,
    required this.startAt,
    required this.endAt,
    this.usageLimit,
    this.usedCount = 0,
    this.status = 'active',
  });

  bool get isActive => status == 'active';
  bool get isExpired => DateTime.parse(endAt).isBefore(DateTime.now().toUtc());
  bool get isNotStarted =>
      DateTime.parse(startAt).isAfter(DateTime.now().toUtc());
  bool get hasUsageRemaining => usageLimit == null || usedCount < usageLimit!;
  bool get isUsable =>
      isActive && !isExpired && !isNotStarted && hasUsageRemaining;

  /// Calculate discount amount for a given subtotal.
  int calculateDiscount(int subtotal) {
    if (subtotal <= 0) return 0;
    int discount;
    if (discountType == DiscountType.fixed) {
      discount = discountValue;
    } else {
      // percentage
      discount = (subtotal * discountValue) ~/ 100;
      if (maxDiscount != null && discount > maxDiscount!) {
        discount = maxDiscount!;
      }
    }
    if (discount < 0) discount = 0;
    if (discount > subtotal) discount = subtotal;
    return discount;
  }

  factory PromotionModel.fromMap(Map<String, dynamic> map) {
    return PromotionModel(
      id: map['id'] as int?,
      code: map['code'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      discountType: map['discount_type'] as String,
      discountValue: map['discount_value'] as int,
      minOrderValue: (map['min_order_value'] as int?) ?? 0,
      maxDiscount: map['max_discount'] as int?,
      startAt: map['start_at'] as String,
      endAt: map['end_at'] as String,
      usageLimit: map['usage_limit'] as int?,
      usedCount: (map['used_count'] as int?) ?? 0,
      status: (map['status'] as String?) ?? 'active',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'title': title,
      'description': description,
      'discount_type': discountType,
      'discount_value': discountValue,
      'min_order_value': minOrderValue,
      'max_discount': maxDiscount,
      'start_at': startAt,
      'end_at': endAt,
      'usage_limit': usageLimit,
      'used_count': usedCount,
      'status': status,
    };
  }

  PromotionModel copyWith({
    int? id,
    String? code,
    String? title,
    String? description,
    String? discountType,
    int? discountValue,
    int? minOrderValue,
    int? maxDiscount,
    String? startAt,
    String? endAt,
    int? usageLimit,
    int? usedCount,
    String? status,
  }) {
    return PromotionModel(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minOrderValue: minOrderValue ?? this.minOrderValue,
      maxDiscount: maxDiscount ?? this.maxDiscount,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      usageLimit: usageLimit ?? this.usageLimit,
      usedCount: usedCount ?? this.usedCount,
      status: status ?? this.status,
    );
  }
}
