import 'package:flutter/material.dart';
import '../data/models/cart_item_detail_model.dart';
import '../data/repositories/cart_repository.dart';
import '../domain/services/cart_service.dart';

/// Manages cart state for the current customer.
class CartProvider extends ChangeNotifier {
  final CartRepository _cartRepo = CartRepository();
  final CartService _cartService = CartService();

  List<CartItemDetailModel> _items = [];
  int _itemCount = 0;
  int _subtotal = 0;
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;
  int? _customerId;

  List<CartItemDetailModel> get items => List.unmodifiable(_items);
  int get itemCount => _itemCount;
  int get subtotal => _subtotal;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  bool get hasUnavailableItem => _items.any((i) => !i.isAvailable);
  String? get errorMessage => _errorMessage;
  int? get customerId => _customerId;

  // ── Init ───────────────────────────────────────────────────────────────

  Future<void> initializeForCustomer(int? cid) async {
    if (cid == null) {
      resetForLogout();
      return;
    }
    _customerId = cid;
    await loadCart();
  }

  Future<void> loadCart() async {
    if (_customerId == null) return;
    _setLoading(true);
    try {
      await _cartRepo.refreshCartPricing(_customerId!);
      final details = await _cartRepo.getCartItemDetails(_customerId!);
      final count = await _cartRepo.getCartItemCount(_customerId!);
      final sub = await _cartRepo.getCartSubtotal(_customerId!);
      _items = details;
      _itemCount = count;
      _subtotal = sub;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load cart.';
    } finally {
      _setLoading(false);
    }
  }

  // ── Add to Cart ────────────────────────────────────────────────────────

  Future<bool> addToCart({
    required int productId,
    required int sizeId,
    required String sugarLevel,
    required String iceLevel,
    required List<int> toppingIds,
    int quantity = 1,
    String? note,
  }) async {
    if (_customerId == null) return false;
    _setUpdating(true);
    try {
      await _cartService.addToCart(
        customerId: _customerId!,
        productId: productId,
        sizeId: sizeId,
        sugarLevel: sugarLevel,
        iceLevel: iceLevel,
        toppingIds: toppingIds,
        quantity: quantity,
        note: note,
      );
      await loadCart();
      _setUpdating(false);
      return true;
    } catch (e, stack) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Add to Cart error: $_errorMessage');
      debugPrintStack(stackTrace: stack);
      _setUpdating(false);
      return false;
    }
  }

  // ── Quantity ───────────────────────────────────────────────────────────

  Future<void> increaseQuantity(int itemId) async {
    if (_customerId == null) return;
    final idx = _items.indexWhere((i) => i.cartItem.id == itemId);
    if (idx == -1) return;
    final newQty = _items[idx].cartItem.quantity + 1;
    await _cartRepo.updateQuantity(itemId, newQty);
    await loadCart();
  }

  Future<void> decreaseQuantity(int itemId) async {
    if (_customerId == null) return;
    final idx = _items.indexWhere((i) => i.cartItem.id == itemId);
    if (idx == -1) return;
    final currentQty = _items[idx].cartItem.quantity;
    if (currentQty <= 1) return; // use removeItem instead
    await _cartRepo.updateQuantity(itemId, currentQty - 1);
    await loadCart();
  }

  // ── Remove ─────────────────────────────────────────────────────────────

  Future<void> removeItem(int itemId) async {
    if (_customerId == null) return;
    await _cartRepo.removeItem(itemId, _customerId!);
    await loadCart();
  }

  // ── Clear ──────────────────────────────────────────────────────────────

  Future<void> clearCart() async {
    if (_customerId == null) return;
    await _cartRepo.clearCart(_customerId!);
    await loadCart();
  }

  // ── Validate ───────────────────────────────────────────────────────────

  Future<List<int>> validateCart() async {
    if (_customerId == null) return [];
    return await _cartRepo.validateCart(_customerId!);
  }

  // ── Logout ─────────────────────────────────────────────────────────────

  void resetForLogout() {
    _items = [];
    _itemCount = 0;
    _subtotal = 0;
    _isLoading = false;
    _isUpdating = false;
    _errorMessage = null;
    _customerId = null;
    notifyListeners();
  }

  // ── Helpers ────────────────────────────────────────────────────────────

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _setUpdating(bool v) {
    _isUpdating = v;
    notifyListeners();
  }
}
