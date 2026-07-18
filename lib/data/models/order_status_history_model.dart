class OrderStatusHistoryModel {
  final int? id;
  final int orderId;
  final String? fromStatus;
  final String toStatus;
  final int? employeeId;
  final String? note;
  final String createdAt;

  const OrderStatusHistoryModel({
    this.id,
    required this.orderId,
    this.fromStatus,
    required this.toStatus,
    this.employeeId,
    this.note,
    required this.createdAt,
  });

  factory OrderStatusHistoryModel.fromMap(Map<String, dynamic> map) {
    return OrderStatusHistoryModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int,
      fromStatus: map['from_status'] as String?,
      toStatus: map['to_status'] as String,
      employeeId: map['employee_id'] as int?,
      note: map['note'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_id': orderId,
      'from_status': fromStatus,
      'to_status': toStatus,
      'employee_id': employeeId,
      'note': note,
      'created_at': createdAt,
    };
  }
}
