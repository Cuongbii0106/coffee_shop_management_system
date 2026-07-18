import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../core/security/password_hasher.dart';
import '../models/customer_model.dart';

/// Database operations for the `customers` table.
class CustomerRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Read ───────────────────────────────────────────────────────────────

  Future<CustomerModel?> findById(int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerModel.fromMap(rows.first);
  }

  // ── Update profile ─────────────────────────────────────────────────────

  Future<void> updateProfile({
    required int customerId,
    required String fullName,
    required String email,
    required String phone,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'customers',
      {
        'full_name': fullName.trim(),
        'email': email.toLowerCase().trim(),
        'phone': phone.trim(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  // ── Avatar ─────────────────────────────────────────────────────────────

  Future<void> updateAvatarPath(int customerId, String path) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'customers',
      {'avatar_path': path, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  // ── Duplicate checks (excluding self) ──────────────────────────────────

  Future<bool> emailExistsForOther(int customerId, String email) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM customers WHERE email = ? AND id != ?',
        [email.toLowerCase().trim(), customerId],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> phoneExistsForOther(int customerId, String phone) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM customers WHERE phone = ? AND id != ?',
        [phone.trim(), customerId],
      ),
    );
    return (count ?? 0) > 0;
  }

  // ── Password ───────────────────────────────────────────────────────────

  /// Verify that [password] matches the stored hash for [customerId].
  Future<bool> verifyCurrentPassword(int customerId, String password) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT password_hash, password_salt FROM customers WHERE id = ?',
      [customerId],
    );
    if (rows.isEmpty) return false;
    final hash = rows.first['password_hash'] as String;
    final salt = rows.first['password_salt'] as String;
    return PasswordHasher.verifyPassword(password, salt, hash);
  }

  /// Change password for [customerId] with a new salt + hash.
  Future<void> changePassword(int customerId, String newPassword) async {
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
}
