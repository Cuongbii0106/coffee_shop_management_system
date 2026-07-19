import '../../core/database/app_database.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/product_size_model.dart';
import '../models/topping_model.dart';

/// Database operations for product catalog.
class ProductRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Categories ─────────────────────────────────────────────────────────

  Future<List<CategoryModel>> getVisibleCategories() async {
    final db = await _db.db;
    final rows = await db.query(
      'categories',
      where: 'status = ?',
      whereArgs: [CategoryStatus.visible],
      orderBy: 'id ASC',
    );
    return rows.map((r) => CategoryModel.fromMap(r)).toList();
  }

  // ── Home products ──────────────────────────────────────────────────────

  Future<List<ProductModel>> getFeaturedProducts() async {
    final db = await _db.db;
    final rows = await db.rawQuery('''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.is_featured = 1
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      ORDER BY p.id ASC
      LIMIT 8
    ''');
    return rows.map((r) => ProductModel.fromMap(r)).toList();
  }

  Future<List<ProductModel>> getBestSellerProducts() async {
    final db = await _db.db;
    final rows = await db.rawQuery('''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.is_best_seller = 1
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      ORDER BY p.id ASC
      LIMIT 8
    ''');
    return rows.map((r) => ProductModel.fromMap(r)).toList();
  }

  Future<List<ProductModel>> getProductsByCategory(int categoryId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.category_id = ?
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      ORDER BY p.name ASC
    ''',
      [categoryId],
    );
    return rows.map((r) => ProductModel.fromMap(r)).toList();
  }

  Future<List<ProductModel>> getAllVisibleProducts() async {
    final db = await _db.db;
    final rows = await db.rawQuery('''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      ORDER BY p.is_best_seller DESC, p.is_featured DESC, p.name ASC
    ''');
    return rows.map((r) => ProductModel.fromMap(r)).toList();
  }

  // ── Search ─────────────────────────────────────────────────────────────

  Future<List<ProductModel>> searchProducts(
    String keyword, {
    int? categoryId,
  }) async {
    final db = await _db.db;
    final like = '%${keyword.trim()}%';

    String sql = '''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE (LOWER(p.name) LIKE LOWER(?) OR LOWER(p.description) LIKE LOWER(?))
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
    ''';
    final args = <dynamic>[like, like];

    if (categoryId != null) {
      sql += ' AND p.category_id = ?';
      args.add(categoryId);
    }

    sql += ' ORDER BY p.is_best_seller DESC, p.name ASC';

    final rows = await db.rawQuery(sql, args);
    return rows.map((r) => ProductModel.fromMap(r)).toList();
  }

  // ── Single product ─────────────────────────────────────────────────────

  Future<ProductModel?> getProductById(int productId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT p.* FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.id = ?
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      LIMIT 1
    ''',
      [productId],
    );
    if (rows.isEmpty) return null;
    return ProductModel.fromMap(rows.first);
  }

  Future<bool> isProductAvailable(int productId) async {
    final product = await getProductById(productId);
    return product != null && product.isInStock;
  }

  // ── Product detail aggregate ───────────────────────────────────────────

  Future<ProductDetailAggregate?> getProductDetail(int productId) async {
    final db = await _db.db;

    final productRows = await db.rawQuery(
      '''
      SELECT p.*, c.name as category_name
      FROM products p
      JOIN categories c ON p.category_id = c.id
      WHERE p.id = ?
        AND p.availability_status NOT IN ('hidden', 'discontinued')
        AND c.status = 'visible'
      LIMIT 1
    ''',
      [productId],
    );

    if (productRows.isEmpty) return null;

    final product = ProductModel.fromMap(productRows.first);
    final categoryName = productRows.first['category_name'] as String? ?? '';

    final sizeRows = await db.query(
      'product_sizes',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'extra_price ASC',
    );
    final sizes = sizeRows.map((r) => ProductSizeModel.fromMap(r)).toList();

    final toppingRows = await db.rawQuery(
      '''
      SELECT t.* FROM toppings t
      JOIN product_toppings pt ON t.id = pt.topping_id
      WHERE pt.product_id = ? AND t.is_available = 1
      ORDER BY t.name ASC
    ''',
      [productId],
    );
    final toppings = toppingRows.map((r) => ToppingModel.fromMap(r)).toList();

    return ProductDetailAggregate(
      product: product,
      categoryName: categoryName,
      sizes: sizes,
      toppings: toppings,
    );
  }

  // ── Sizes / Toppings individually ──────────────────────────────────────

  Future<List<ProductSizeModel>> getProductSizes(int productId) async {
    final db = await _db.db;
    final rows = await db.query(
      'product_sizes',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'extra_price ASC',
    );
    return rows.map((r) => ProductSizeModel.fromMap(r)).toList();
  }

  Future<List<ToppingModel>> getAvailableToppings(int productId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT t.* FROM toppings t
      JOIN product_toppings pt ON t.id = pt.topping_id
      WHERE pt.product_id = ? AND t.is_available = 1
    ''',
      [productId],
    );
    return rows.map((r) => ToppingModel.fromMap(r)).toList();
  }
}

/// Aggregate returned by [ProductRepository.getProductDetail].
class ProductDetailAggregate {
  final ProductModel product;
  final String categoryName;
  final List<ProductSizeModel> sizes;
  final List<ToppingModel> toppings;

  const ProductDetailAggregate({
    required this.product,
    required this.categoryName,
    required this.sizes,
    required this.toppings,
  });
}
