import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'database_tables.dart';
import 'database_seeder.dart';

/// Central SQLite database singleton for BrewMate.
///
/// All database access goes through this class.
/// Screens and providers must NOT write raw SQL.
class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();
  static Future<Database>? _databaseFuture;

  /// The current schema version. Increment when changing tables.
  static const int _version = 7;

  // ── Initialization ─────────────────────────────────────────────────────

  /// Single shared future — prevents multiple concurrent openDatabase calls.
  Future<Database> get database {
    _databaseFuture ??= _init();
    return _databaseFuture!;
  }

  /// Shorthand alias — same as [database].
  Future<Database> get db => database;

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'brewmate.db');
    debugPrint('[DB_INIT_START] path=$path');

    Database database;
    try {
      database = await openDatabase(
        path,
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: _onConfigure,
      );
    } catch (e, stack) {
      debugPrint('[DB_INIT_ERROR] $e');
      debugPrint('[DB_INIT_STACK] $stack');
      _databaseFuture = null; // allow retry
      rethrow;
    }

    debugPrint('[DB_INIT_DONE] version=${await database.getVersion()}');

    // Validate schema — must throw if critical tables are missing.
    await _validateSchema(database);

    // Idempotent demo-account seeding — failure here is non-fatal.
    try {
      await DatabaseSeeder.ensureDemoAccounts(database);
    } catch (e, stack) {
      debugPrint('[DB_SEED_ERROR] $e');
      debugPrint('[DB_SEED_STACK] $stack');
    }

    return database;
  }

  Future<void> _validateSchema(Database db) async {
    final required = [
      'customers',
      'employees',
      'roles',
      'products',
      'categories',
      'orders',
      'order_items',
    ];
    for (final table in required) {
      final exists = Sqflite.firstIntValue(
        await db.rawQuery(
          "SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name=?",
          [table],
        ),
      );
      if (exists == null || exists == 0) {
        _databaseFuture = null;
        throw Exception('Required table missing: $table');
      }
    }
    // Idempotent: add missing columns using PRAGMA table_info (not try/catch)
    final columns = await db.rawQuery('PRAGMA table_info(orders)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();
    debugPrint('[ORDERS_SCHEMA] $columnNames');

    if (!columnNames.contains('processed_by_employee_id')) {
      await db.execute(
        'ALTER TABLE orders ADD COLUMN processed_by_employee_id INTEGER REFERENCES employees(id) ON DELETE SET NULL',
      );
      debugPrint('[DB_REPAIR] added processed_by_employee_id');
    }
    if (!columnNames.contains('updated_at')) {
      await db.execute('ALTER TABLE orders ADD COLUMN updated_at TEXT');
      debugPrint('[DB_REPAIR] added updated_at');
    }

    // Ensure index exists
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_orders_processed_by ON orders(processed_by_employee_id)',
    );

    final integrity = await db.rawQuery('PRAGMA integrity_check');
    debugPrint('[DB_INTEGRITY] ${integrity.first.values.first}');
  }

  /// Enable foreign keys on every connection.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Create all tables and seed initial data.
  Future<void> _onCreate(Database db, int version) async {
    for (final tableSql in DatabaseTables.allTables) {
      await db.execute(tableSql);
    }
    await _createIndexes(db);
    for (final idx in DatabaseTables.menuIndexes) {
      await db.execute(idx);
    }
    for (final idx in DatabaseTables.campaignIndexes) {
      await db.execute(idx);
    }
    await DatabaseSeeder.seed(db);
    // Add Standard size only for products without any sizes
    await db.rawInsert('''
      INSERT OR IGNORE INTO product_sizes (product_id, name, extra_price)
      SELECT p.id, 'Standard', 0 FROM products p
      WHERE NOT EXISTS (SELECT 1 FROM product_sizes ps WHERE ps.product_id = p.id)
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customers_email ON customers(email)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_category_status ON products(category_id, availability_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_orders_customer_created ON orders(customer_id, created_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_orders_customer_status ON orders(customer_id, order_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cart_items_cart_key ON cart_items(cart_id, customization_key)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_feedbacks_product ON feedbacks(product_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recent_searches_customer ON recent_searches(customer_id, searched_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_customer_created ON notifications(customer_id, created_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_customer_read ON notifications(customer_id, is_read)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_order ON notifications(order_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_employees_email ON employees(email)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_employees_phone ON employees(phone)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_employees_code ON employees(employee_code)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_employees_role_status ON employees(role_id, status)',
    );
  }

  /// Handle future schema migrations.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createIndexes(db);
    }
    if (oldVersion < 3) {
      await db.execute(DatabaseTables.createRoles);
      await db.execute(DatabaseTables.createEmployees);
      await db.execute(DatabaseTables.createNotifications);
      await _createIndexes(db);
      await DatabaseSeeder.seedRolesAndEmployees(db);
    }
    if (oldVersion < 4) {
      await db.execute(DatabaseTables.alterOrdersAddProcessedBy);
      await db.execute(DatabaseTables.alterOrdersAddUpdatedAt);
      await db.execute(DatabaseTables.createOrderStatusHistory);
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_orders_processed_by ON orders(processed_by_employee_id)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_orders_status_created ON orders(order_status, created_at)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_order_status_history_order ON order_status_history(order_id, created_at)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_order_status_history_employee ON order_status_history(employee_id, created_at)',
      );
    }
    if (oldVersion < 5) {
      await db.execute(DatabaseTables.createAuditLogs);
      for (final idx in DatabaseTables.menuIndexes) {
        await db.execute(idx);
      }
      // Add Standard size for products without sizes
      await db.execute('''
        INSERT INTO product_sizes (product_id, name, extra_price)
        SELECT p.id, 'Standard', 0 FROM products p
        WHERE NOT EXISTS (SELECT 1 FROM product_sizes ps WHERE ps.product_id = p.id)
      ''');
    }
    if (oldVersion < 6) {
      await db.execute(DatabaseTables.createSystemSettings);
      await DatabaseSeeder.seedSystemSettings(db);
    }
    if (oldVersion < 7) {
      await db.execute(DatabaseTables.createCampaigns);
      await db.execute(DatabaseTables.createCampaignRecipients);
      for (final idx in DatabaseTables.campaignIndexes) {
        await db.execute(idx);
      }
    }
  }
}
