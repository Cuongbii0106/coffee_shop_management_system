/// OTP purpose constants.
class OtpPurpose {
  OtpPurpose._();
  static const String resetPassword = 'reset_password';
}

/// Model for the `otp_requests` table.
class OtpModel {
  final int? id;
  final int customerId;
  final String destination;
  final String otpHash;
  final String purpose;
  final String expiresAt;
  final String? verifiedAt;
  final int attempts;
  final String createdAt;

  const OtpModel({
    this.id,
    required this.customerId,
    required this.destination,
    required this.otpHash,
    required this.purpose,
    required this.expiresAt,
    this.verifiedAt,
    this.attempts = 0,
    required this.createdAt,
  });

  bool get isExpired =>
      DateTime.parse(expiresAt).isBefore(DateTime.now().toUtc());

  bool get isVerified => verifiedAt != null;

  factory OtpModel.fromMap(Map<String, dynamic> map) {
    return OtpModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      destination: map['destination'] as String,
      otpHash: map['otp_hash'] as String,
      purpose: map['purpose'] as String,
      expiresAt: map['expires_at'] as String,
      verifiedAt: map['verified_at'] as String?,
      attempts: (map['attempts'] as int?) ?? 0,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'destination': destination,
      'otp_hash': otpHash,
      'purpose': purpose,
      'expires_at': expiresAt,
      'verified_at': verifiedAt,
      'attempts': attempts,
      'created_at': createdAt,
    };
  }

  OtpModel copyWith({
    int? id,
    int? customerId,
    String? destination,
    String? otpHash,
    String? purpose,
    String? expiresAt,
    String? verifiedAt,
    int? attempts,
    String? createdAt,
  }) {
    return OtpModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      destination: destination ?? this.destination,
      otpHash: otpHash ?? this.otpHash,
      purpose: purpose ?? this.purpose,
      expiresAt: expiresAt ?? this.expiresAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      attempts: attempts ?? this.attempts,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
