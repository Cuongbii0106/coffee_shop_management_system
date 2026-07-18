class PaymentModel {
  final int? id;
  final int orderId;
  final String method;
  final int amount;
  final String status;
  final String? transactionCode;
  final String? paidAt;
  final String createdAt;

  const PaymentModel({
    this.id,
    required this.orderId,
    required this.method,
    required this.amount,
    required this.status,
    this.transactionCode,
    this.paidAt,
    required this.createdAt,
  });

  bool get isPaid => status == 'paid';

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int,
      method: map['method'] as String,
      amount: map['amount'] as int,
      status: map['status'] as String,
      transactionCode: map['transaction_code'] as String?,
      paidAt: map['paid_at'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_id': orderId,
      'method': method,
      'amount': amount,
      'status': status,
      'transaction_code': transactionCode,
      'paid_at': paidAt,
      'created_at': createdAt,
    };
  }
}
