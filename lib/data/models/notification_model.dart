class NotificationType {
  NotificationType._();
  static const String orderStatus = 'order_status';
  static const String promotion = 'promotion';
  static const String system = 'system';
}

class NotificationModel {
  final int? id;
  final int customerId;
  final int? orderId;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String createdAt;

  const NotificationModel({
    this.id,
    required this.customerId,
    this.orderId,
    required this.title,
    required this.message,
    this.type = NotificationType.orderStatus,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      orderId: map['order_id'] as int?,
      title: map['title'] as String,
      message: map['message'] as String,
      type: (map['type'] as String?) ?? NotificationType.orderStatus,
      isRead: (map['is_read'] as int?) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'order_id': orderId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt,
    };
  }
}
