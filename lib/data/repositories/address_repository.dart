import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/customer_address_model.dart';

/// Database operations for the `customer_addresses` table.
class AddressRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Read ───────────────────────────────────────────────────────────────

  Future<List<CustomerAddressModel>> getByCustomerId(int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'customer_addresses',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'is_default DESC, created_at DESC',
    );
    return rows.map((r) => CustomerAddressModel.fromMap(r)).toList();
  }

  Future<CustomerAddressModel?> getDefaultAddress(int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'customer_addresses',
      where: 'customer_id = ? AND is_default = 1',
      whereArgs: [customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerAddressModel.fromMap(rows.first);
  }

  Future<CustomerAddressModel?> findById(int addressId) async {
    final db = await _db.db;
    final rows = await db.query(
      'customer_addresses',
      where: 'id = ?',
      whereArgs: [addressId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CustomerAddressModel.fromMap(rows.first);
  }

  Future<bool> belongsToCustomer(int addressId, int customerId) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM customer_addresses WHERE id = ? AND customer_id = ?',
        [addressId, customerId],
      ),
    );
    return (count ?? 0) > 0;
  }

  // ── Create ─────────────────────────────────────────────────────────────

  Future<CustomerAddressModel> add(CustomerAddressModel address) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();

    return await db.transaction((txn) async {
      // If this is the first address, make it default automatically
      final count = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT COUNT(*) FROM customer_addresses WHERE customer_id = ?',
          [address.customerId],
        ),
      );
      final shouldBeDefault = (count ?? 0) == 0;

      final id = await txn.insert('customer_addresses', {
        'customer_id': address.customerId,
        'recipient_name': address.recipientName.trim(),
        'phone': address.phone.trim(),
        'address_line': address.addressLine.trim(),
        'delivery_note': address.deliveryNote?.trim().isEmpty == true
            ? null
            : address.deliveryNote?.trim(),
        'is_default': shouldBeDefault ? 1 : 0,
        'created_at': now,
        'updated_at': now,
      });

      final rows = await txn.query(
        'customer_addresses',
        where: 'id = ?',
        whereArgs: [id],
      );
      return CustomerAddressModel.fromMap(rows.first);
    });
  }

  // ── Update ─────────────────────────────────────────────────────────────

  Future<void> update(CustomerAddressModel address) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'customer_addresses',
      {
        'recipient_name': address.recipientName.trim(),
        'phone': address.phone.trim(),
        'address_line': address.addressLine.trim(),
        'delivery_note': address.deliveryNote?.trim().isEmpty == true
            ? null
            : address.deliveryNote?.trim(),
        'updated_at': now,
      },
      where: 'id = ? AND customer_id = ?',
      whereArgs: [address.id, address.customerId],
    );
  }

  // ── Delete ─────────────────────────────────────────────────────────────

  Future<void> delete(int addressId, int customerId) async {
    final db = await _db.db;

    await db.transaction((txn) async {
      // Check if this is the default address
      final addr = await txn.query(
        'customer_addresses',
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
        limit: 1,
      );
      if (addr.isEmpty) return;
      final wasDefault = (addr.first['is_default'] as int?) == 1;

      // Delete the address
      await txn.delete(
        'customer_addresses',
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
      );

      // If it was default, pick a new default from remaining addresses
      if (wasDefault) {
        final remaining = await txn.query(
          'customer_addresses',
          where: 'customer_id = ?',
          whereArgs: [customerId],
          orderBy: 'created_at ASC',
          limit: 1,
        );
        if (remaining.isNotEmpty) {
          final newDefaultId = remaining.first['id'] as int;
          await txn.update(
            'customer_addresses',
            {'is_default': 1},
            where: 'id = ?',
            whereArgs: [newDefaultId],
          );
        }
      }
    });
  }

  // ── Set default ────────────────────────────────────────────────────────

  Future<void> setDefault(int addressId, int customerId) async {
    final db = await _db.db;

    await db.transaction((txn) async {
      // Verify ownership
      final belongs = await txn.query(
        'customer_addresses',
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
        limit: 1,
      );
      if (belongs.isEmpty) return;

      // Unset all
      await txn.update(
        'customer_addresses',
        {'is_default': 0},
        where: 'customer_id = ?',
        whereArgs: [customerId],
      );

      // Set the target
      await txn.update(
        'customer_addresses',
        {'is_default': 1},
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
      );
    });
  }
}
