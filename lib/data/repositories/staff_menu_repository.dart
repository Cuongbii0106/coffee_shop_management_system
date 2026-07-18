import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/category_model.dart';
import '../models/product_size_model.dart';
import '../models/topping_model.dart';

class StaffMenuRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Categories ─────────────────────────────────────────────────────────

  Future<List<CategoryModel>> getAllCategoriesForStaff() async {
    final db = await _db.db;
    final rows = await db.query('categories', orderBy: 'name ASC');
    return rows.map((r) => CategoryModel.fromMap(r)).toList();
  }

  Future<CategoryModel?> getById(int id) async {
    final db = await _db.db;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<bool> nameExists(String name, {int? excludeId}) async {
    final db = await _db.db;
    final n = name.trim();
    if (excludeId != null) {
      final count = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM categories WHERE name = ? AND id != ? COLLATE NOCASE',
          [n, excludeId],
        ),
      );
      return (count ?? 0) > 0;
    }
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM categories WHERE name = ? COLLATE NOCASE',
        [n],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<int> createCategory(CategoryModel cat) async {
    final db = await _db.db;
    return await db.insert('categories', cat.toMap());
  }

  Future<void> updateCategory(CategoryModel cat) async {
    final db = await _db.db;
    await db.update(
      'categories',
      cat.toMap(),
      where: 'id = ?',
      whereArgs: [cat.id],
    );
  }

  // ── Products ───────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllForStaff({
    int? categoryId,
    String? status,
    String? keyword,
  }) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    if (categoryId != null) {
      conds.add('p.category_id = ?');
      args.add(categoryId);
    }
    if (status != null && status != 'all') {
      conds.add('p.availability_status = ?');
      args.add(status);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add('(p.name LIKE ? OR p.description LIKE ?)');
      args.addAll([k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    return await db.rawQuery('''
      SELECT p.*, c.name as category_name FROM products p
      JOIN categories c ON p.category_id = c.id
      $where ORDER BY p.name ASC
    ''', args);
  }

  Future<Map<String, dynamic>?> getProductDetailForStaff(int productId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT p.*, c.name as category_name FROM products p JOIN categories c ON p.category_id = c.id WHERE p.id = ?',
      [productId],
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<List<ProductSizeModel>> getSizes(int productId) async {
    final db = await _db.db;
    final rows = await db.query(
      'product_sizes',
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    return rows.map((r) => ProductSizeModel.fromMap(r)).toList();
  }

  Future<List<int>> getToppingIds(int productId) async {
    final db = await _db.db;
    final rows = await db.query(
      'product_toppings',
      columns: ['topping_id'],
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    return rows.map((r) => r['topping_id'] as int).toList();
  }

  Future<List<ToppingModel>> getAllToppings() async {
    final db = await _db.db;
    final rows = await db.query(
      'toppings',
      where: 'is_available = 1',
      orderBy: 'name ASC',
    );
    return rows.map((r) => ToppingModel.fromMap(r)).toList();
  }

  Future<int> createProduct(Map<String, dynamic> data) async {
    final db = await _db.db;
    return await db.insert('products', data);
  }

  Future<void> updateProduct(int id, Map<String, dynamic> data) async {
    final db = await _db.db;
    await db.update('products', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceSizes(
    int productId,
    List<Map<String, dynamic>> sizes,
  ) async {
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.delete(
        'product_sizes',
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      for (final s in sizes) {
        await txn.insert('product_sizes', {'product_id': productId, ...s});
      }
    });
  }

  Future<void> replaceToppings(int productId, List<int> toppingIds) async {
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.delete(
        'product_toppings',
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      for (final tid in toppingIds) {
        await txn.insert('product_toppings', {
          'product_id': productId,
          'topping_id': tid,
        });
      }
    });
  }
}
