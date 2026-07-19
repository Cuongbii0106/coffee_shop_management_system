import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Seeds sample data only when the corresponding table is empty.
///
/// Money is INTEGER (VND). Dates are ISO-8601 UTC.
class DatabaseSeeder {
  DatabaseSeeder._();

  static Future<void> seed(Database db) async {
    await _seedCategories(db);
    await _seedProducts(db);
    await _seedSizes(db);
    await _seedToppings(db);
    await _seedProductToppings(db);
    await _seedPromotions(db);
    await _seedDemoCustomer(db);
    await seedRolesAndEmployees(db);
    await seedSystemSettings(db);
  }

  /// Idempotent startup check — seeds missing demo accounts without
  /// touching existing real accounts. Safe to call on every app launch.
  static Future<void> ensureDemoAccounts(Database db) async {
    await _seedRoles(db); // ensure roles exist before employees
    await _seedEmployees(db); // per-account idempotent check
  }

  static Future<void> seedSystemSettings(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM system_settings'),
    );
    if (count != null && count > 0) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final defaults = [
      {
        'setting_key': 'delivery_fee',
        'setting_value': '15000',
        'value_type': 'integer',
        'description': 'Flat delivery fee in VND',
        'created_at': now,
        'updated_at': now,
      },
      {
        'setting_key': 'store_open',
        'setting_value': 'true',
        'value_type': 'boolean',
        'description': 'Whether the store accepts orders',
        'created_at': now,
        'updated_at': now,
      },
      {
        'setting_key': 'maintenance_mode',
        'setting_value': 'false',
        'value_type': 'boolean',
        'description': 'Maintenance mode on/off',
        'created_at': now,
        'updated_at': now,
      },
    ];
    for (final s in defaults) {
      await db.insert(
        'system_settings',
        s,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  /// Seed roles and demo staff/admin accounts.
  /// Safe to call from both onCreate and onUpgrade (checks for existing data).
  static Future<void> seedRolesAndEmployees(Database db) async {
    await _seedRoles(db);
    await _seedEmployees(db);
  }

  // ── Categories ─────────────────────────────────────────────────────────

  static Future<void> _seedCategories(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM categories'),
    );
    if (count != null && count > 0) return;

    const now = '2026-07-01T00:00:00.000Z';
    final categories = [
      {
        'name': 'Coffee',
        'image_path': null,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      },
      {
        'name': 'Latte',
        'image_path': null,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      },
      {
        'name': 'Cappuccino',
        'image_path': null,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      },
      {
        'name': 'Cold Brew',
        'image_path': null,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      },
      {
        'name': 'Bakery',
        'image_path': null,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      },
    ];
    for (final c in categories) {
      await db.insert('categories', c);
    }
  }

  // ── Products ───────────────────────────────────────────────────────────

  static Future<void> _seedProducts(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM products'),
    );
    if (count != null && count > 0) return;

    // Category lookup: Coffee=1, Latte=2, Cappuccino=3, Cold Brew=4, Bakery=5
    const now = '2026-07-01T00:00:00.000Z';
    final products = [
      // Coffee (cat 1)
      {
        'category_id': 1,
        'name': 'Classic Latte',
        'description':
            'Rich espresso with velvety steamed milk and a light foam layer.',
        'image_path':
            'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400',
        'base_price': 90000,
        'promotional_price': 75000,
        'is_best_seller': 1,
        'is_featured': 1,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      {
        'category_id': 1,
        'name': 'Iced Americano',
        'description':
            'Bold espresso shots poured over ice-cold water for a crisp finish.',
        'image_path':
            'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=400',
        'base_price': 76000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      // Latte (cat 2)
      {
        'category_id': 2,
        'name': 'Hazelnut Cappuccino',
        'description':
            'Rich espresso with velvety steamed milk, hazelnut syrup, and a dusting of cocoa powder.',
        'image_path':
            'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=400',
        'base_price': 104000,
        'promotional_price': 88000,
        'is_best_seller': 1,
        'is_featured': 1,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      {
        'category_id': 2,
        'name': 'Caramel Frappe',
        'description':
            'Blended ice, espresso, caramel syrup and whipped cream — sweet and indulgent.',
        'image_path':
            'https://images.unsplash.com/photo-1578314675249-a6910f80cc39?w=400',
        'base_price': 120000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 1,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      // Cappuccino (cat 3)
      {
        'category_id': 3,
        'name': 'Classic Cappuccino',
        'description':
            'Equal parts espresso, steamed milk and thick foam for a timeless taste.',
        'image_path':
            'https://images.unsplash.com/photo-1534778101976-62847782c213?w=400',
        'base_price': 80000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      {
        'category_id': 3,
        'name': 'Vanilla Cappuccino',
        'description':
            'Classic cappuccino infused with sweet vanilla syrup — comfort in a cup.',
        'image_path':
            'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=400',
        'base_price': 90000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      // Cold Brew (cat 4)
      {
        'category_id': 4,
        'name': 'Vanilla Cold Brew',
        'description':
            'Slow-steeped cold brew with a touch of vanilla and served over ice.',
        'image_path':
            'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=400',
        'base_price': 116000,
        'promotional_price': null,
        'is_best_seller': 1,
        'is_featured': 1,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      {
        'category_id': 4,
        'name': 'Salted Caramel Cold Brew',
        'description':
            'Cold brew topped with salted caramel cream — rich, smooth, and irresistible.',
        'image_path':
            'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400',
        'base_price': 130000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      // Bakery (cat 5)
      {
        'category_id': 5,
        'name': 'Butter Croissant',
        'description':
            'Golden, flaky French croissant made with premium butter.',
        'image_path':
            'https://images.unsplash.com/photo-1555507036-ab1f4038024a?w=400',
        'base_price': 64000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': now,
        'updated_at': now,
      },
      {
        'category_id': 5,
        'name': 'Chocolate Muffin',
        'description':
            'Rich chocolate muffin with melted chocolate chips inside.',
        'image_path':
            'https://images.unsplash.com/photo-1607958996333-41aef7caefaa?w=400',
        'base_price': 76000,
        'promotional_price': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'out_of_stock',
        'created_at': now,
        'updated_at': now,
      },
    ];
    for (final p in products) {
      await db.insert('products', p);
    }
  }

  // ── Sizes ──────────────────────────────────────────────────────────────

  static Future<void> _seedSizes(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM product_sizes'),
    );
    if (count != null && count > 0) return;

    // All drinks have M (default +0) and L (+15000 extra)
    // Products 1-8 are drinks; 9-10 (bakery) have no sizes.
    final drinkIds = [1, 2, 3, 4, 5, 6, 7, 8];
    for (final pid in drinkIds) {
      await db.insert('product_sizes', {
        'product_id': pid,
        'name': 'M',
        'extra_price': 0,
      });
      await db.insert('product_sizes', {
        'product_id': pid,
        'name': 'L',
        'extra_price': 15000,
      });
    }
  }

  // ── Toppings ───────────────────────────────────────────────────────────

  static Future<void> _seedToppings(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM toppings'),
    );
    if (count != null && count > 0) return;

    final toppings = [
      {'name': 'Boba', 'price': 10000, 'is_available': 1},
      {'name': 'Jelly', 'price': 8000, 'is_available': 1},
      {'name': 'Pudding', 'price': 12000, 'is_available': 1},
      {'name': 'Coconut', 'price': 10000, 'is_available': 1},
    ];
    for (final t in toppings) {
      await db.insert('toppings', t);
    }
  }

  // ── Product-Toppings ───────────────────────────────────────────────────

  static Future<void> _seedProductToppings(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM product_toppings'),
    );
    if (count != null && count > 0) return;

    // All toppings available for all 8 drinks
    for (int pid = 1; pid <= 8; pid++) {
      for (int tid = 1; tid <= 4; tid++) {
        await db.insert('product_toppings', {
          'product_id': pid,
          'topping_id': tid,
        });
      }
    }
  }

  // ── Promotions ─────────────────────────────────────────────────────────

  static Future<void> _seedPromotions(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM promotions'),
    );
    if (count != null && count > 0) return;

    final now = DateTime.now().toUtc();
    final promotions = [
      {
        'code': 'BREW2FREE',
        'title': '15% Off Your Order',
        'description': 'Get 15% off your entire order.',
        'discount_type': 'percentage',
        'discount_value': 15,
        'min_order_value': 100000, // 100,000 VND
        'max_discount': 50000, // max 50,000 VND discount
        'start_at': now.subtract(const Duration(days: 30)).toIso8601String(),
        'end_at': now.add(const Duration(days: 30)).toIso8601String(),
        'usage_limit': 100,
        'used_count': 0,
        'status': 'active',
      },
      {
        'code': 'WELCOME10',
        'title': 'Welcome – \$2 Off',
        'description': '\$2 off your first order.',
        'discount_type': 'fixed',
        'discount_value': 50000, // 50,000 VND fixed
        'min_order_value': 120000,
        'max_discount': null,
        'start_at': now.subtract(const Duration(days: 60)).toIso8601String(),
        'end_at': now.add(const Duration(days: 180)).toIso8601String(),
        'usage_limit': null,
        'used_count': 0,
        'status': 'active',
      },
      {
        'code': 'SUMMER50',
        'title': '50% Off Cold Brew',
        'description': 'Get 50% off any cold brew drink.',
        'discount_type': 'percentage',
        'discount_value': 50,
        'min_order_value': 80000,
        'max_discount': 60000,
        'start_at': now.subtract(const Duration(days: 60)).toIso8601String(),
        'end_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        'usage_limit': 50,
        'used_count': 20,
        'status': 'active', // Expired by date but status still active for demo
      },
      {
        'code': 'COFFEELOVER',
        'title': '20% Off Coffee',
        'description': '20% off any coffee drink.',
        'discount_type': 'percentage',
        'discount_value': 20,
        'min_order_value': 300000, // Very high min order
        'max_discount': 40000,
        'start_at': now.toIso8601String(),
        'end_at': now.add(const Duration(days: 90)).toIso8601String(),
        'usage_limit': 50,
        'used_count': 0,
        'status': 'active',
      },
    ];
    for (final p in promotions) {
      await db.insert('promotions', p);
    }
  }

  // ── Demo Customer ──────────────────────────────────────────────────────

  static Future<void> _seedDemoCustomer(Database db) async {
    // No demo customer is pre-seeded.
    // Customers are created through the Register screen.
  }

  // ── Roles ─────────────────────────────────────────────────────────────

  static Future<void> _seedRoles(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM roles'),
    );
    if (count != null && count > 0) return;

    const now = '2026-07-01T00:00:00.000Z';
    await db.insert('roles', {
      'name': 'staff',
      'description': 'Staff member',
      'created_at': now,
      'updated_at': now,
    });
    // Manager role is NOT pre-seeded — it can be created manually via UC30.
    await db.insert('roles', {
      'name': 'admin',
      'description': 'System administrator',
      'created_at': now,
      'updated_at': now,
    });
  }

  // ── Demo Employees (idempotent per-account with collision detection) ──

  static Future<void> _seedEmployees(Database db) async {
    const now = '2026-07-01T00:00:00.000Z';
    final conflicts = <String>[];

    // ── Staff demo: staff@brewmate.com / staff123 ────────────────────────
    await _seedEmployee(
      db,
      now,
      conflicts,
      email: 'staff@brewmate.com',
      code: 'STF001',
      name: 'BrewMate Staff',
      phone: '0900000001',
      password: 'staff123',
      roleName: 'staff',
    );

    // ── Admin demo: admin@brewmate.com / admin123 ────────────────────────
    await _seedEmployee(
      db,
      now,
      conflicts,
      email: 'admin@brewmate.com',
      code: 'ADM001',
      name: 'BrewMate Admin',
      phone: '0900000002',
      password: 'admin123',
      roleName: 'admin',
    );

    if (conflicts.isNotEmpty) {
      debugPrint('[SEED_CONFLICT] ${conflicts.join('; ')}');
    }
  }

  static Future<void> _seedEmployee(
    Database db,
    String now,
    List<String> conflicts, {
    required String email,
    required String code,
    required String name,
    required String phone,
    required String password,
    required String roleName,
  }) async {
    final lowerEmail = email.toLowerCase();

    // Lookup role ID by name — no hardcoded IDs
    final roleRows = await db.rawQuery(
      'SELECT id FROM roles WHERE LOWER(name) = LOWER(?) LIMIT 1',
      [roleName],
    );
    if (roleRows.isEmpty) {
      conflicts.add('$roleName role not found in roles table — skipping seed.');
      return;
    }
    final roleId = roleRows.first['id'] as int;

    // Check for collision: same email but different code, or same code but different email
    final rows = await db.rawQuery(
      'SELECT employee_code, email FROM employees WHERE LOWER(email) = ? OR employee_code = ?',
      [lowerEmail, code],
    );

    if (rows.isEmpty) {
      // Safe to insert
      final salt = _generateSalt();
      final hash = _hashPassword(password, salt);
      await db.insert('employees', {
        'role_id': roleId,
        'employee_code': code,
        'full_name': name,
        'email': email,
        'phone': phone,
        'password_hash': hash,
        'password_salt': salt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });
      debugPrint('[SEED_OK] $roleName demo inserted: $email / $code');
      return;
    }

    // Records exist — check for mismatches
    for (final row in rows) {
      final existingCode = row['employee_code'] as String;
      final existingEmail = (row['email'] as String).toLowerCase();

      if (existingEmail == lowerEmail && existingCode == code) {
        // Exact match — already seeded, nothing to do
        debugPrint(
          '[SEED_SKIP] $roleName demo already present: $email / $code',
        );
        return;
      }

      // Partial collision — email matches but code differs, or vice versa
      conflicts.add(
        '$roleName demo conflict: wanted $email/$code, found $existingEmail/$existingCode',
      );
    }
  }

  /// Hash a password using the same format as PasswordHasher.
  static String _hashPassword(String password, String salt) {
    final combined = '$salt:$password';
    final bytes = utf8.encode(combined);
    return sha256.convert(bytes).toString();
  }

  static String _generateSalt() {
    final r = _RandomSecure();
    final bytes = List<int>.generate(32, (_) => r.nextInt(256));
    return base64Url.encode(bytes);
  }
}

class _RandomSecure {
  final _random = Random.secure();
  int nextInt(int max) => _random.nextInt(max);
}
