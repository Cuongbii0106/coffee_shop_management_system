import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../core/database/app_database.dart';
import '../../data/models/customer_model.dart';

/// Business logic for cart operations, including the add-to-cart transaction.
class CartService {
  final AppDatabase _db = AppDatabase.instance;

  // ── Customization Key ──────────────────────────────────────────────────

  /// Build a stable, order-independent key from customization options.
  static String buildCustomizationKey({
    required int productId,
    required String sizeName,
    required String sugarLevel,
    required String iceLevel,
    required List<int> toppingIds,
    String? note,
  }) {
    final sorted = List<int>.from(toppingIds)..sort();
    final raw =
        '$productId|$sizeName|$sugarLevel|$iceLevel|${sorted.join(',')}|${note?.trim() ?? ''}';
    return sha256.convert(utf8.encode(raw)).toString();
  }

  // ── Add to Cart ────────────────────────────────────────────────────────

  /// Full transactional add-to-cart. All prices are read from DB, never trusted from UI.
  Future<void> addToCart({
    required int customerId,
    required int productId,
    required int sizeId,
    required String sugarLevel,
    required String iceLevel,
    required List<int> toppingIds,
    int quantity = 1,
    String? note,
  }) async {
    if (quantity < 1 || quantity > 99) {
      throw Exception('Invalid quantity.');
    }

    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      // 1. Verify customer exists and is active
      final custRows = await txn.query(
        'customers',
        where: 'id = ? AND status = ?',
        whereArgs: [customerId, CustomerStatus.active],
        limit: 1,
      );
      if (custRows.isEmpty) throw Exception('Account not available.');

      // 2. Get or create cart
      var cartRows = await txn.query(
        'carts',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        limit: 1,
      );
      int cartId;
      if (cartRows.isEmpty) {
        cartId = await txn.insert('carts', {
          'customer_id': customerId,
          'created_at': now,
          'updated_at': now,
        });
      } else {
        cartId = cartRows.first['id'] as int;
      }

      // 3. Verify product is in_stock with visible category
      final pRows = await txn.rawQuery(
        '''
        SELECT p.* FROM products p
        JOIN categories c ON p.category_id = c.id
        WHERE p.id = ? AND p.availability_status = 'in_stock' AND c.status = 'visible'
        LIMIT 1
      ''',
        [productId],
      );
      if (pRows.isEmpty) throw Exception('Product is not available.');

      final product = pRows.first;
      final effectivePrice = _effectivePriceFromRow(product);

      // 4. Verify size belongs to product
      final sRows = await txn.query(
        'product_sizes',
        where: 'id = ? AND product_id = ?',
        whereArgs: [sizeId, productId],
        limit: 1,
      );
      if (sRows.isEmpty) throw Exception('Selected size is not available.');
      final sizeName = sRows.first['name'] as String;
      final sizeExtraPrice = (sRows.first['extra_price'] as int?) ?? 0;

      // 5. Verify toppings belong to product and are available
      final sortedToppings = List<int>.from(toppingIds)..sort();
      final List<Map<String, dynamic>> toppingSnapshots = [];
      for (final tid in sortedToppings) {
        final tRows = await txn.rawQuery(
          '''
          SELECT t.* FROM toppings t
          JOIN product_toppings pt ON t.id = pt.topping_id
          WHERE pt.product_id = ? AND t.id = ? AND t.is_available = 1
          LIMIT 1
        ''',
          [productId, tid],
        );
        if (tRows.isEmpty) {
          throw Exception('Selected topping is not available.');
        }
        toppingSnapshots.add(tRows.first);
      }

      // 6. Build customization key
      final key = buildCustomizationKey(
        productId: productId,
        sizeName: sizeName,
        sugarLevel: sugarLevel,
        iceLevel: iceLevel,
        toppingIds: sortedToppings,
        note: note,
      );

      // 7. Find existing item with same cart + key
      final existingRows = await txn.query(
        'cart_items',
        where: 'cart_id = ? AND customization_key = ?',
        whereArgs: [cartId, key],
        limit: 1,
      );

      if (existingRows.isNotEmpty) {
        // Increase quantity
        final existing = existingRows.first;
        final newQty = (existing['quantity'] as int) + quantity;
        if (newQty > 99) throw Exception('Maximum quantity is 99 per item.');
        await txn.update(
          'cart_items',
          {'quantity': newQty},
          where: 'id = ?',
          whereArgs: [existing['id']],
        );
      } else {
        // Insert new item
        final itemId = await txn.insert('cart_items', {
          'cart_id': cartId,
          'product_id': productId,
          'size_name': sizeName,
          'size_extra_price': sizeExtraPrice,
          'sugar_level': sugarLevel,
          'ice_level': iceLevel,
          'quantity': quantity,
          'unit_price': effectivePrice,
          'note': note?.trim().isEmpty == true ? null : note?.trim(),
          'customization_key': key,
        });

        // Insert topping snapshots
        for (final ts in toppingSnapshots) {
          await txn.insert('cart_item_toppings', {
            'cart_item_id': itemId,
            'topping_id': ts['id'] as int,
            'topping_name': ts['name'] as String,
            'topping_price': ts['price'] as int,
          });
        }
      }

      // 8. Update cart timestamp
      await txn.update(
        'carts',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [cartId],
      );
    });
  }

  int _effectivePriceFromRow(Map<String, dynamic> row) {
    final base = row['base_price'] as int;
    final promo = row['promotional_price'] as int?;
    if (promo != null && promo >= 0 && promo < base) return promo;
    return base;
  }
}
