import 'dart:math';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../core/security/password_hasher.dart';
import '../models/customer_model.dart';
import '../models/otp_model.dart';

/// Handles all authentication-related database operations.
///
/// No raw SQL is exposed to callers — this repository translates
/// business operations into parameterized queries.
class AuthRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Register ───────────────────────────────────────────────────────────

  /// Create a new customer and an empty cart in a single transaction.
  Future<CustomerModel> registerCustomer({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);

    return await db.transaction((txn) async {
      // 1. Insert customer
      final customerId = await txn.insert('customers', {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'email': email.toLowerCase().trim(),
        'password_hash': hash,
        'password_salt': salt,
        'loyalty_points': 0,
        'status': CustomerStatus.active,
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      // 2. Create empty cart for the customer
      await txn.insert('carts', {
        'customer_id': customerId,
        'created_at': now,
        'updated_at': now,
      });

      // 3. Return the created customer
      final rows = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: [customerId],
      );
      return CustomerModel.fromMap(rows.first);
    });
  }

  // ── Login ──────────────────────────────────────────────────────────────

  /// Find customer by email (case-insensitive) or phone.
  Future<CustomerModel?> findCustomerByEmailOrPhone(String input) async {
    final db = await _db.db;
    final trimmed = input.trim();
    final rows = await db.query(
      'customers',
      where: 'email = ? OR phone = ?',
      whereArgs: [trimmed.toLowerCase(), trimmed],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerModel.fromMap(rows.first);
  }

  /// Find customer by email only.
  Future<CustomerModel?> findByEmail(String email) async {
    final db = await _db.db;
    final rows = await db.query(
      'customers',
      where: 'email = ?',
      whereArgs: [email.toLowerCase().trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerModel.fromMap(rows.first);
  }

  /// Find customer by ID.
  Future<CustomerModel?> findById(int id) async {
    final db = await _db.db;
    final rows = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerModel.fromMap(rows.first);
  }

  // ── Duplicate checks ───────────────────────────────────────────────────

  Future<bool> emailExists(String email) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM customers WHERE email = ?', [
        email.toLowerCase().trim(),
      ]),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> phoneExists(String phone) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM customers WHERE phone = ?', [
        phone.trim(),
      ]),
    );
    return (count ?? 0) > 0;
  }

  // ── Login attempts ─────────────────────────────────────────────────────

  /// Increment failed_login_attempts. Auto-locks if ≥ 6.
  Future<void> incrementFailedAttempts(int customerId) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();

    // Get current count
    final rows = await db.rawQuery(
      'SELECT failed_login_attempts FROM customers WHERE id = ?',
      [customerId],
    );
    if (rows.isEmpty) return;
    final current = (rows.first['failed_login_attempts'] as int?) ?? 0;
    final newCount = current + 1;
    final isLocked = newCount >= 6; // more than 5 = lock on 6th

    await db.update(
      'customers',
      {
        'failed_login_attempts': newCount,
        if (isLocked) 'status': CustomerStatus.locked,
        if (isLocked) 'locked_at': now,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  /// Reset failed_login_attempts to 0.
  Future<void> resetFailedAttempts(int customerId) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'customers',
      {'failed_login_attempts': 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  // ── OTP ────────────────────────────────────────────────────────────────

  /// Generate a random 6-digit OTP, hash it, and store.
  /// Returns the raw OTP (for debug display only).
  /// In production, OTP would be sent via email/SMS — never returned here.
  String _generateRawOtp() {
    final random = Random.secure();
    final otp = 100000 + random.nextInt(900000); // 6 digits
    return otp.toString();
  }

  /// Hash an OTP code with SHA-256.
  String _hashOtp(String otp) {
    return sha256.convert(utf8.encode(otp)).toString();
  }

  /// Create an OTP request. Invalidates previous OTPs for same customer+purpose.
  /// Returns the raw OTP for demo/debug purposes only.
  Future<String> createOtp({
    required int customerId,
    required String destination,
    required String purpose,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc();
    final expiresAt = now.add(const Duration(minutes: 5));
    final rawOtp = _generateRawOtp();
    final otpHash = _hashOtp(rawOtp);

    await db.transaction((txn) async {
      // Invalidate previous unverified OTPs for same customer + purpose
      await txn.update(
        'otp_requests',
        {'verified_at': 'expired'},
        where: 'customer_id = ? AND purpose = ? AND verified_at IS NULL',
        whereArgs: [customerId, purpose],
      );

      // Insert new OTP
      await txn.insert('otp_requests', {
        'customer_id': customerId,
        'destination': destination,
        'otp_hash': otpHash,
        'purpose': purpose,
        'expires_at': expiresAt.toIso8601String(),
        'attempts': 0,
        'created_at': now.toIso8601String(),
      });
    });

    return rawOtp;
  }

  /// Find an OTP record by its primary key.
  Future<OtpModel?> findOtpById(int otpId) async {
    final db = await _db.db;
    final rows = await db.query(
      'otp_requests',
      where: 'id = ?',
      whereArgs: [otpId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OtpModel.fromMap(rows.first);
  }

  /// Find the latest unverified OTP for a customer and purpose.
  Future<OtpModel?> findLatestOtp({
    required int customerId,
    required String purpose,
  }) async {
    final db = await _db.db;
    final rows = await db.query(
      'otp_requests',
      where: 'customer_id = ? AND purpose = ? AND verified_at IS NULL',
      whereArgs: [customerId, purpose],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OtpModel.fromMap(rows.first);
  }

  /// Compute a one-time reset token from the verified OTP record.
  /// Uses the exact verified_at string stored in DB — never generates a new one.
  String _computeResetToken(int customerId, int otpId, String verifiedAt) {
    final payload = '$customerId|$otpId|$verifiedAt|brewmate-reset';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  /// Verify an OTP code. Returns a reset token + otpId if valid, null otherwise.
  /// The reset token is proof that OTP verification completed server-side.
  Future<OtpVerificationResult?> verifyOtp({
    required OtpModel otp,
    required String rawOtp,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc();

    // Check expired
    if (otp.isExpired) return null;

    // Check already verified — idempotent, return same token
    if (otp.isVerified && otp.id != null) {
      final token = _computeResetToken(
        otp.customerId,
        otp.id!,
        otp.verifiedAt!,
      );
      return OtpVerificationResult(otpId: otp.id!, resetToken: token);
    }

    // Check hash
    if (_hashOtp(rawOtp) != otp.otpHash) {
      await db.update(
        'otp_requests',
        {'attempts': otp.attempts + 1},
        where: 'id = ?',
        whereArgs: [otp.id],
      );
      return null;
    }

    // Mark as verified — use ONE timestamp for both DB and token
    final verifiedAt = now.toIso8601String();
    await db.update(
      'otp_requests',
      {'verified_at': verifiedAt, 'attempts': otp.attempts + 1},
      where: 'id = ?',
      whereArgs: [otp.id],
    );

    if (otp.id == null) return null;

    final token = _computeResetToken(otp.customerId, otp.id!, verifiedAt);
    debugPrint(
      '[OTP_TOKEN_CREATE] customerId=${otp.customerId} otpId=${otp.id}',
    );
    return OtpVerificationResult(otpId: otp.id!, resetToken: token);
  }

  /// Validate a reset token against the EXACT OTP record by primary key.
  /// Returns the customerId if valid, null otherwise.
  Future<int?> validateResetToken({
    required int customerId,
    required int otpId,
    required String resetToken,
  }) async {
    final otp = await findOtpById(otpId);
    debugPrint(
      '[RESET_TOKEN_RECORD] found=${otp != null} verifiedAt=${otp?.verifiedAt} expired=${otp?.isExpired}',
    );

    if (otp == null) return null;
    if (otp.customerId != customerId) {
      debugPrint('[RESET_ACCESS_DENIED] reason=customer_mismatch');
      return null;
    }
    if (!otp.isVerified) {
      debugPrint('[RESET_ACCESS_DENIED] reason=not_verified');
      return null;
    }
    if (otp.isExpired) {
      debugPrint('[RESET_ACCESS_DENIED] reason=expired');
      return null;
    }
    if (otp.verifiedAt == 'expired') {
      debugPrint('[RESET_ACCESS_DENIED] reason=already_used');
      return null;
    }

    final expectedToken = _computeResetToken(
      otp.customerId,
      otp.id!,
      otp.verifiedAt!,
    );
    final matched = expectedToken == resetToken;
    debugPrint('[RESET_TOKEN_COMPARE] matched=$matched');

    if (!matched) return null;
    return customerId;
  }

  /// Invalidate (expire) all OTPs for a customer + purpose.
  /// Prevents token reuse after password reset.
  Future<void> invalidateAllOtps(int customerId, String purpose) async {
    final db = await _db.db;
    await db.update(
      'otp_requests',
      {'verified_at': 'expired'},
      where: 'customer_id = ? AND purpose = ? AND verified_at IS NOT NULL',
      whereArgs: [customerId, purpose],
    );
  }

  // ── Reset password ─────────────────────────────────────────────────────

  Future<void> resetPassword({
    required int customerId,
    required String newPassword,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(newPassword, salt);

    await db.update(
      'customers',
      {'password_hash': hash, 'password_salt': salt, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  // ── Change password (authenticated) ────────────────────────────────────

  Future<void> changePassword({
    required int customerId,
    required String newPassword,
  }) async {
    return resetPassword(customerId: customerId, newPassword: newPassword);
  }
}

/// Internal result from OTP verification.
class OtpVerificationResult {
  final int otpId;
  final String resetToken;
  const OtpVerificationResult({required this.otpId, required this.resetToken});
}
