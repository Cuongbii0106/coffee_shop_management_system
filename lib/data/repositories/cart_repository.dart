import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/cart_item_detail_model.dart';
import '../models/cart_item_model.dart';
import '../models/cart_item_topping_model.dart';
import '../models/cart_model.dart';
import '../models/product_model.dart';

/// All cart database operations with ownership checks.
class CartRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Cart ───────────────────────────────────────────────────────────────

  Future<CartModel> getOrCreateCart(int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'carts',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      limit: 1,
    );
    if (rows.isNotEmpty) return CartModel.fromMap(rows.first);

    final now = DateTime.now().toUtc().toIso8601String();
    final id = await db.insert('carts', {
      'customer_id': customerId,
      'created_at': now,
      'updated_at': now,
    });
    final newRows = await db.query('carts', where: 'id = ?', whereArgs: [id]);
    return CartModel.fromMap(newRows.first);
  }

  Future<CartModel?> getCartByCustomerId(int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'carts',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CartModel.fromMap(rows.first);
  }

  // ── Cart Items by Customer ─────────────────────────────────────────────

  Future<List<CartItemModel>> getCartItems(
    int customerId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT ci.* FROM cart_items ci
      JOIN carts c ON ci.cart_id = c.id
      WHERE c.customer_id = ?
      ORDER BY ci.id ASC
    ''',
      [customerId],
    );
    return rows.map((r) => CartItemModel.fromMap(r)).toList();
  }

  Future<List<CartItemDetailModel>> getCartItemDetails(
    int customerId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    // Join cart_items + products + categories for availability check
    final rows = await db.rawQuery(
      '''
      SELECT ci.*, p.name as product_name, p.image_path as product_image_path,
             p.availability_status,
             c2.status as category_status
      FROM cart_items ci
      JOIN carts c ON ci.cart_id = c.id
      LEFT JOIN products p ON ci.product_id = p.id
      LEFT JOIN categories c2 ON p.category_id = c2.id
      WHERE c.customer_id = ?
      ORDER BY ci.id ASC
    ''',
      [customerId],
    );

    final result = <CartItemDetailModel>[];
    for (final row in rows) {
      final item = CartItemModel.fromMap(row);
      final av = row['availability_status'] as String?;
      final catStatus = row['category_status'] as String?;
      bool isAvailable = av == 'in_stock' && catStatus == 'visible';

      // Check size still exists for this product
      if (isAvailable) {
        final sizeExists = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM product_sizes WHERE product_id = ? AND name = ?',
            [item.productId, item.sizeName],
          ),
        );
        if (sizeExists == 0) isAvailable = false;
      }

      // Load toppings + validate each
      final toppingRows = await db.query(
        'cart_item_toppings',
        where: 'cart_item_id = ?',
        whereArgs: [item.id],
      );
      final toppings = toppingRows
          .map((t) => CartItemToppingModel.fromMap(t))
          .toList();

      if (isAvailable) {
        for (final t in toppings) {
          final valid = Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(*) FROM toppings t2 JOIN product_toppings pt ON t2.id = pt.topping_id '
              'WHERE pt.product_id = ? AND t2.id = ? AND t2.is_available = 1',
              [item.productId, t.toppingId],
            ),
          );
          if (valid == 0) {
            isAvailable = false;
            break;
          }
        }
      }

      result.add(
        CartItemDetailModel(
          cartItem: item,
          productName: (row['product_name'] as String?) ?? 'Unknown Product',
          productImagePath: row['product_image_path'] as String?,
          isAvailable: isAvailable,
          toppings: toppings,
        ),
      );
    }
    return result;
  }

  // ── Count & Subtotal ───────────────────────────────────────────────────

  Future<int> getCartItemCount(int customerId) async {
    final db = await _db.db;
    final sum = Sqflite.firstIntValue(
      await db.rawQuery(
        '''
      SELECT COALESCE(SUM(ci.quantity), 0)
      FROM cart_items ci
      JOIN carts c ON ci.cart_id = c.id
      WHERE c.customer_id = ?
    ''',
        [customerId],
      ),
    );
    return sum ?? 0;
  }

  Future<int> getCartSubtotal(int customerId) async {
    final db = await _db.db;
    // Sum over items: (unit_price + size_extra + topping_total) * quantity
    // topping_total computed from cart_item_toppings
    final rows = await db.rawQuery(
      '''
      SELECT ci.id, ci.unit_price, ci.size_extra_price, ci.quantity,
        COALESCE(
          (SELECT SUM(cit.topping_price) FROM cart_item_toppings cit WHERE cit.cart_item_id = ci.id),
          0
        ) as topping_sum
      FROM cart_items ci
      JOIN carts c ON ci.cart_id = c.id
      WHERE c.customer_id = ?
    ''',
      [customerId],
    );

    int total = 0;
    for (final r in rows) {
      final up = (r['unit_price'] as int?) ?? 0;
      final se = (r['size_extra_price'] as int?) ?? 0;
      final ts = (r['topping_sum'] as int?) ?? 0;
      final qty = (r['quantity'] as int?) ?? 0;
      total += (up + se + ts) * qty;
    }
    return total;
  }

  // ── Ownership check ────────────────────────────────────────────────────

  Future<bool> cartItemBelongsToCustomer(int itemId, int customerId) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        '''
      SELECT COUNT(*) FROM cart_items ci
      JOIN carts c ON ci.cart_id = c.id
      WHERE ci.id = ? AND c.customer_id = ?
    ''',
        [itemId, customerId],
      ),
    );
    return (count ?? 0) > 0;
  }

  // ── Quantity ───────────────────────────────────────────────────────────

  Future<void> updateQuantity(int itemId, int newQuantity) async {
    final db = await _db.db;
    if (newQuantity < 1) newQuantity = 1;
    if (newQuantity > 99) newQuantity = 99;
    final cartRows = await db.rawQuery(
      'SELECT cart_id FROM cart_items WHERE id = ?',
      [itemId],
    );
    if (cartRows.isEmpty) return;
    final cartId = cartRows.first['cart_id'] as int;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'cart_items',
      {'quantity': newQuantity},
      where: 'id = ?',
      whereArgs: [itemId],
    );
    await db.update(
      'carts',
      {'updated_at': now},
      where: 'id = ?',
      whereArgs: [cartId],
    );
  }

  // ── Remove ─────────────────────────────────────────────────────────────

  Future<void> removeItem(int itemId, int customerId) async {
    final db = await _db.db;
    // Verify ownership then delete (cascade will remove toppings)
    final belongs = await cartItemBelongsToCustomer(itemId, customerId);
    if (!belongs) return;
    await db.delete('cart_items', where: 'id = ?', whereArgs: [itemId]);
    // Update cart timestamp
    final cart = await getCartByCustomerId(customerId);
    if (cart != null) {
      final now = DateTime.now().toUtc().toIso8601String();
      await db.update(
        'carts',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [cart.id],
      );
    }
  }

  // ── Clear ──────────────────────────────────────────────────────────────

  Future<void> clearCart(int customerId) async {
    final db = await _db.db;
    await db.rawDelete(
      '''
      DELETE FROM cart_items WHERE cart_id IN
        (SELECT id FROM carts WHERE customer_id = ?)
    ''',
      [customerId],
    );
  }

  // ── Refresh pricing ────────────────────────────────────────────────────

  Future<void> refreshCartPricing(int customerId) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final cart = await getCartByCustomerId(customerId);
    if (cart == null) return;

    final items = await getCartItems(customerId);
    for (final item in items) {
      // Get current product effective price
      final pRows = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [item.productId],
        limit: 1,
      );
      if (pRows.isEmpty) continue;
      final product = ProductModel.fromMap(pRows.first);
      final newPrice = product.effectivePrice;

      // Get current size extra price
      int newSizeExtra = item.sizeExtraPrice;
      final sRows = await db.query(
        'product_sizes',
        where: 'product_id = ? AND name = ?',
        whereArgs: [item.productId, item.sizeName],
        limit: 1,
      );
      if (sRows.isNotEmpty) {
        newSizeExtra = (sRows.first['extra_price'] as int?) ?? 0;
      }

      await db.update(
        'cart_items',
        {'unit_price': newPrice, 'size_extra_price': newSizeExtra},
        where: 'id = ?',
        whereArgs: [item.id],
      );

      // Update topping snapshot prices
      final tRows = await db.query(
        'cart_item_toppings',
        where: 'cart_item_id = ?',
        whereArgs: [item.id],
      );
      for (final t in tRows) {
        final tid = t['topping_id'] as int;
        final currT = await db.query(
          'toppings',
          where: 'id = ?',
          whereArgs: [tid],
          limit: 1,
        );
        if (currT.isNotEmpty) {
          final newToppingPrice = (currT.first['price'] as int?) ?? 0;
          await db.update(
            'cart_item_toppings',
            {'topping_price': newToppingPrice},
            where: 'cart_item_id = ? AND topping_id = ?',
            whereArgs: [item.id, tid],
          );
        }
      }
    }
    if (cart.id != null) {
      await db.update(
        'carts',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [cart.id],
      );
    }
  }

  // ── Validate Cart ──────────────────────────────────────────────────────

  Future<List<int>> validateCart(int customerId) async {
    final items = await getCartItemDetails(customerId);
    return items
        .where((detail) => !detail.isAvailable)
        .map((d) => d.cartItem.id!)
        .toList();
  }
}
