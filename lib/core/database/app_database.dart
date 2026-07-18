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
  static const int _version = 2;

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
    await DatabaseSeeder.seed(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_customers_email ON customers(email)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_category_status ON products(category_id, availability_status)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_orders_customer_created ON orders(customer_id, created_at)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_orders_customer_status ON orders(customer_id, order_status)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_cart_items_cart_key ON cart_items(cart_id, customization_key)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_feedbacks_product ON feedbacks(product_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_recent_searches_customer ON recent_searches(customer_id, searched_at)');
  }

  /// Handle future schema migrations.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createIndexes(db);
    }
  }

}
