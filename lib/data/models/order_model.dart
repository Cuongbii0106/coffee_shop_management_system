class OrderStatus {
  OrderStatus._();
  static const String pendingConfirmation = 'pending_confirmation';
  static const String confirmed = 'confirmed';
  static const String preparing = 'preparing';
  static const String ready = 'ready';
  static const String delivering = 'delivering';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
}

class PaymentStatus {
  PaymentStatus._();
  static const String unpaid = 'unpaid';
  static const String pending = 'pending';
  static const String paid = 'paid';
  static const String failed = 'failed';
  static const String refunded = 'refunded';
}

class PaymentMethod {
  PaymentMethod._();
  static const String cash = 'cash';
  static const String bankTransfer = 'bank_transfer';
  static const String card = 'card';
  static const String eWallet = 'e_wallet';
}

class OrderModel {
  final int? id;
  final String orderCode;
  final int customerId;
  final int? addressId;
  final String recipientName;
  final String recipientPhone;
  final String deliveryAddress;
  final String? deliveryNote;
  final int subtotal;
  final int discountAmount;
  final int deliveryFee;
  final int totalAmount;
  final int? promotionId;
  final String? voucherCode;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final String? cancelReason;
  final String? estimatedAt;
  final String createdAt;
  final String? confirmedAt;
  final String? preparingAt;
  final String? readyAt;
  final String? deliveringAt;
  final String? completedAt;
  final String? cancelledAt;

  const OrderModel({
    this.id,
    required this.orderCode,
    required this.customerId,
    this.addressId,
    required this.recipientName,
    required this.recipientPhone,
    required this.deliveryAddress,
    this.deliveryNote,
    required this.subtotal,
    this.discountAmount = 0,
    this.deliveryFee = 0,
    required this.totalAmount,
    this.promotionId,
    this.voucherCode,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderStatus,
    this.cancelReason,
    this.estimatedAt,
    required this.createdAt,
    this.confirmedAt,
    this.preparingAt,
    this.readyAt,
    this.deliveringAt,
    this.completedAt,
    this.cancelledAt,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      id: map['id'] as int?,
      orderCode: map['order_code'] as String,
      customerId: map['customer_id'] as int,
      addressId: map['address_id'] as int?,
      recipientName: map['recipient_name'] as String,
      recipientPhone: map['recipient_phone'] as String,
      deliveryAddress: map['delivery_address'] as String,
      deliveryNote: map['delivery_note'] as String?,
      subtotal: map['subtotal'] as int,
      discountAmount: (map['discount_amount'] as int?) ?? 0,
      deliveryFee: (map['delivery_fee'] as int?) ?? 0,
      totalAmount: map['total_amount'] as int,
      promotionId: map['promotion_id'] as int?,
      voucherCode: map['voucher_code'] as String?,
      paymentMethod: map['payment_method'] as String,
      paymentStatus: map['payment_status'] as String,
      orderStatus: map['order_status'] as String,
      cancelReason: map['cancel_reason'] as String?,
      estimatedAt: map['estimated_at'] as String?,
      createdAt: map['created_at'] as String,
      confirmedAt: map['confirmed_at'] as String?,
      preparingAt: map['preparing_at'] as String?,
      readyAt: map['ready_at'] as String?,
      deliveringAt: map['delivering_at'] as String?,
      completedAt: map['completed_at'] as String?,
      cancelledAt: map['cancelled_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_code': orderCode,
      'customer_id': customerId,
      'address_id': addressId,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'delivery_address': deliveryAddress,
      'delivery_note': deliveryNote,
      'subtotal': subtotal,
      'discount_amount': discountAmount,
      'delivery_fee': deliveryFee,
      'total_amount': totalAmount,
      'promotion_id': promotionId,
      'voucher_code': voucherCode,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'order_status': orderStatus,
      'cancel_reason': cancelReason,
      'estimated_at': estimatedAt,
      'created_at': createdAt,
      'confirmed_at': confirmedAt,
      'preparing_at': preparingAt,
      'ready_at': readyAt,
      'delivering_at': deliveringAt,
      'completed_at': completedAt,
      'cancelled_at': cancelledAt,
    };
  }
}
