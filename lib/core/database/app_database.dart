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
  static Database? _database;

  /// The current schema version. Increment when changing tables.
  static const int _version = 7;

  // ── Initialization ─────────────────────────────────────────────────────

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _init();
    return _database!;
  }

  /// Shorthand alias — same as [database].
  Future<Database> get db => database;

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'brewmate.db');

    return await openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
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
    // Ensure all products have at least one size
    await db.rawInsert('''
      INSERT OR IGNORE INTO product_sizes (product_id, name, extra_price)
      SELECT id, 'Standard', 0 FROM products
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
