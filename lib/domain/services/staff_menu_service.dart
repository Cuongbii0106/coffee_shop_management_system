import '../../core/database/app_database.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/staff_menu_repository.dart';

class StaffMenuService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final StaffMenuRepository _menuRepo = StaffMenuRepository();

  Future<void> _authorize(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null || !e.isActive) throw Exception('Access Denied.');
    if (!e.isStaff && !e.isManager && !e.isAdmin)
      throw Exception('Access Denied.');
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  // ── Category ───────────────────────────────────────────────────────────

  Future<CategoryModel> createCategory({
    required int employeeId,
    required String name,
    String? imagePath,
  }) async {
    await _authorize(employeeId);
    final n = name.trim();
    if (n.isEmpty) throw Exception('Category name is required.');
    if (await _menuRepo.nameExists(n))
      throw Exception('Category name already exists.');
    final db = await _db.db;
    return await db.transaction((txn) async {
      final now = _now();
      final id = await txn.insert('categories', {
        'name': n,
        'image_path': imagePath,
        'status': 'visible',
        'created_at': now,
        'updated_at': now,
      });
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.categoryCreated,
        'entity_type': 'category',
        'entity_id': id,
        'created_at': now,
      });
      final rows = await txn.query(
        'categories',
        where: 'id = ?',
        whereArgs: [id],
      );
      return CategoryModel.fromMap(rows.first);
    });
  }

  Future<void> updateCategory({
    required int employeeId,
    required CategoryModel cat,
  }) async {
    await _authorize(employeeId);
    final n = cat.name.trim();
    if (n.isEmpty) throw Exception('Category name is required.');
    if (await _menuRepo.nameExists(n, excludeId: cat.id))
      throw Exception('Category name already exists.');
    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'categories',
        {'name': n, 'image_path': cat.imagePath, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [cat.id],
      );
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.categoryUpdated,
        'entity_type': 'category',
        'entity_id': cat.id,
        'created_at': now,
      });
    });
  }

  Future<void> changeCategoryStatus({
    required int employeeId,
    required int categoryId,
    required String newStatus,
  }) async {
    await _authorize(employeeId);
    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'categories',
        {'status': newStatus, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [categoryId],
      );
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.categoryStatusChanged,
        'entity_type': 'category',
        'entity_id': categoryId,
        'details': newStatus,
        'created_at': now,
      });
    });
  }

  // ── Product ────────────────────────────────────────────────────────────

  Future<int> createProduct({
    required int employeeId,
    required String name,
    String? description,
    String? imagePath,
    required int categoryId,
    required int basePrice,
    int? promotionalPrice,
    bool isBestSeller = false,
    bool isFeatured = false,
    String availability = 'in_stock',
    required List<Map<String, String>> sizes,
    required List<int> toppingIds,
  }) async {
    await _authorize(employeeId);
    final n = name.trim();
    if (n.isEmpty) throw Exception('Product name is required.');
    if (basePrice <= 0) throw Exception('Base price must be greater than 0.');
    if (promotionalPrice != null &&
        (promotionalPrice < 0 || promotionalPrice >= basePrice)) {
      throw Exception('Invalid promotional price.');
    }
    final cat = await _menuRepo.getById(categoryId);
    if (cat == null) throw Exception('Category not found.');
    if (cat.status == 'discontinued')
      throw Exception('Cannot add product to a discontinued category.');
    if (sizes.isEmpty) throw Exception('At least one size is required.');

    final db = await _db.db;
    return await db.transaction((txn) async {
      final now = _now();
      final pid = await txn.insert('products', {
        'category_id': categoryId,
        'name': n,
        'description': description?.trim(),
        'image_path': imagePath,
        'base_price': basePrice,
        'promotional_price': promotionalPrice,
        'is_best_seller': isBestSeller ? 1 : 0,
        'is_featured': isFeatured ? 1 : 0,
        'availability_status': availability,
        'created_at': now,
        'updated_at': now,
      });
      for (final s in sizes) {
        await txn.insert('product_sizes', {
          'product_id': pid,
          'name': s['name'],
          'extra_price': int.tryParse(s['price'] ?? '0') ?? 0,
        });
      }
      for (final tid in toppingIds) {
        await txn.insert('product_toppings', {
          'product_id': pid,
          'topping_id': tid,
        });
      }
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.productCreated,
        'entity_type': 'product',
        'entity_id': pid,
        'created_at': now,
      });
      return pid;
    });
  }

  Future<void> updateProduct({
    required int employeeId,
    required int productId,
    required String name,
    String? description,
    String? imagePath,
    required int categoryId,
    required int basePrice,
    int? promotionalPrice,
    bool isBestSeller = false,
    bool isFeatured = false,
    required List<Map<String, String>> sizes,
    required List<int> toppingIds,
  }) async {
    await _authorize(employeeId);
    final n = name.trim();
    if (n.isEmpty) throw Exception('Product name is required.');
    if (basePrice <= 0) throw Exception('Base price must be greater than 0.');
    if (promotionalPrice != null &&
        (promotionalPrice < 0 || promotionalPrice >= basePrice)) {
      throw Exception('Invalid promotional price.');
    }
    if (sizes.isEmpty) throw Exception('At least one size is required.');

    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'products',
        {
          'category_id': categoryId,
          'name': n,
          'description': description?.trim(),
          'image_path': imagePath,
          'base_price': basePrice,
          'promotional_price': promotionalPrice,
          'is_best_seller': isBestSeller ? 1 : 0,
          'is_featured': isFeatured ? 1 : 0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );
      // Replace sizes
      await txn.delete(
        'product_sizes',
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      for (final s in sizes) {
        await txn.insert('product_sizes', {
          'product_id': productId,
          'name': s['name'],
          'extra_price': int.tryParse(s['price'] ?? '0') ?? 0,
        });
      }
      // Replace toppings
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
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.productUpdated,
        'entity_type': 'product',
        'entity_id': productId,
        'created_at': now,
      });
    });
  }

  Future<void> changeAvailability({
    required int employeeId,
    required int productId,
    required bool inStock,
  }) async {
    await _authorize(employeeId);
    final newStatus = inStock ? 'in_stock' : 'out_of_stock';
    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'products',
        {'availability_status': newStatus, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [productId],
      );
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.productAvailabilityChanged,
        'entity_type': 'product',
        'entity_id': productId,
        'details': newStatus,
        'created_at': now,
      });
    });
  }

  Future<void> discontinueProduct({
    required int employeeId,
    required int productId,
  }) async {
    await _authorize(employeeId);
    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'products',
        {'availability_status': 'discontinued', 'updated_at': now},
        where: 'id = ?',
        whereArgs: [productId],
      );
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.productDiscontinued,
        'entity_type': 'product',
        'entity_id': productId,
        'created_at': now,
      });
    });
  }
}
