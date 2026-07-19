import 'dart:async';

import 'package:flutter/material.dart';
import '../data/models/cart_item_detail_model.dart';
import '../data/models/customer_address_model.dart';
import '../data/models/promotion_model.dart';
import '../data/repositories/address_repository.dart';
import '../data/repositories/cart_repository.dart';
import '../data/repositories/system_settings_repository.dart';
import '../domain/services/checkout_service.dart';

class CheckoutProvider extends ChangeNotifier {
  final CartRepository _cartRepo = CartRepository();
  final AddressRepository _addressRepo = AddressRepository();
  final CheckoutService _checkoutService = CheckoutService();
  final SystemSettingsRepository _settingsRepo = SystemSettingsRepository();

  List<CartItemDetailModel> _cartItems = [];
  List<CustomerAddressModel> _addresses = [];
  CustomerAddressModel? _selectedAddress;
  PromotionModel? _selectedPromotion;
  String _paymentMethod = 'cash';
  int _subtotal = 0;
  int _discountAmount = 0;
  int _deliveryFeeAmount = 15000;
  int _totalAmount = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  int? _customerId;

  // Getters
  List<CartItemDetailModel> get cartItems => List.unmodifiable(_cartItems);
  List<CustomerAddressModel> get addresses => List.unmodifiable(_addresses);
  CustomerAddressModel? get selectedAddress => _selectedAddress;
  PromotionModel? get selectedPromotion => _selectedPromotion;
  String get paymentMethod => _paymentMethod;
  int get subtotal => _subtotal;
  int get discountAmount => _discountAmount;
  int get deliveryFeeAmount => _deliveryFeeAmount;
  int get totalAmount => _totalAmount;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get canPlaceOrder =>
      _cartItems.isNotEmpty &&
      _selectedAddress != null &&
      _paymentMethod.isNotEmpty &&
      !_isSubmitting &&
      _cartItems.every((i) => i.isAvailable);

  Future<void> initialize(int customerId) async {
    if (_isLoading) {
      debugPrint('[CHECKOUT_INIT] Already loading, skipping duplicate call');
      return;
    }

    debugPrint('[CHECKOUT_INIT_START]');
    debugPrint('[CHECKOUT_CUSTOMER_ID] id=$customerId');

    _customerId = customerId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // ── Step 1: Load delivery fee ──────────────────────────────────
      debugPrint('[CHECKOUT_SETTINGS_START]');
      final fee = await _settingsRepo
          .getInt('delivery_fee', fallback: 15000)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException(
              '[CHECKOUT_SETTINGS_TIMEOUT] Loading delivery fee timed out',
            ),
          );
      _deliveryFeeAmount = fee ?? 15000;
      debugPrint('[CHECKOUT_SETTINGS_DONE] deliveryFee=$_deliveryFeeAmount');

      // ── Step 2: Load cart items ────────────────────────────────────
      debugPrint('[CHECKOUT_CART_START] customerId=$customerId');
      _cartItems = await _cartRepo
          .getCartItemDetails(customerId)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () => throw TimeoutException(
              '[CHECKOUT_CART_TIMEOUT] Loading cart items timed out',
            ),
          );
      debugPrint('[CHECKOUT_CART_DONE] itemCount=${_cartItems.length}');

      // ── Step 3: Load addresses ─────────────────────────────────────
      debugPrint('[CHECKOUT_ADDRESS_START] customerId=$customerId');
      _addresses = await _addressRepo
          .getByCustomerId(customerId)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException(
              '[CHECKOUT_ADDRESS_TIMEOUT] Loading addresses timed out',
            ),
          );
      debugPrint('[CHECKOUT_ADDRESS_DONE] addressCount=${_addresses.length}');

      // ── Step 4: Load subtotal ──────────────────────────────────────
      debugPrint('[CHECKOUT_SUBTOTAL_START]');
      _subtotal = await _cartRepo
          .getCartSubtotal(customerId)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException(
              '[CHECKOUT_SUBTOTAL_TIMEOUT] Loading subtotal timed out',
            ),
          );
      debugPrint('[CHECKOUT_SUBTOTAL_DONE] subtotal=$_subtotal');

      // ── Step 5: Select default/first address ───────────────────────
      _selectedAddress = _addresses.isNotEmpty
          ? (_addresses.firstWhere(
              (a) => a.isDefault,
              orElse: () => _addresses.first,
            ))
          : null;
      debugPrint(
        '[CHECKOUT_ADDRESS_SELECTED] ${_selectedAddress != null ? "id=${_selectedAddress!.id}" : "NULL (no address)"}',
      );

      // ── Step 6: Recalculate totals ─────────────────────────────────
      _recalculate();
      _errorMessage = null;
      debugPrint(
        '[CHECKOUT_INIT_DONE] subtotal=$_subtotal deliveryFee=$_deliveryFeeAmount total=$_totalAmount',
      );
    } catch (error, stackTrace) {
      debugPrint('[CHECKOUT_INIT_ERROR] $error');
      debugPrint('[CHECKOUT_INIT_STACK] $stackTrace');
      _errorMessage = error
          .toString()
          .replaceFirst('BusinessException: ', '')
          .replaceFirst('Exception: ', '');
      // Reset data on failure so UI doesn't show stale state
      _cartItems = [];
      _addresses = [];
      _selectedAddress = null;
      _subtotal = 0;
      _totalAmount = 0;
    } finally {
      _isLoading = false;
      debugPrint(
        '[CHECKOUT_INIT_FINALLY] isLoading=$_isLoading errorMessage=$_errorMessage',
      );
      notifyListeners();
    }
  }

  void selectAddress(CustomerAddressModel? addr) {
    _selectedAddress = addr;
    notifyListeners();
  }

  void selectPromotion(PromotionModel? promo) {
    _selectedPromotion = promo;
    _recalculate();
    notifyListeners();
  }

  void removePromotion() {
    _selectedPromotion = null;
    _discountAmount = 0;
    _recalculate();
    notifyListeners();
  }

  void selectPaymentMethod(String method) {
    _paymentMethod = method;
    notifyListeners();
  }

  void _recalculate() {
    if (_selectedPromotion != null && _selectedPromotion!.isUsable) {
      if (_subtotal >= _selectedPromotion!.minOrderValue) {
        _discountAmount = _selectedPromotion!.calculateDiscount(_subtotal);
      } else {
        _discountAmount = 0;
      }
    } else {
      _discountAmount = 0;
    }
    _totalAmount = _subtotal - _discountAmount + _deliveryFeeAmount;
    if (_totalAmount < 0) _totalAmount = 0;
  }

  Future<int?> placeOrder() async {
    if (_customerId == null || _selectedAddress == null) {
      debugPrint(
        '[CHECKOUT_PLACE_ORDER] Cannot place order: customerId=$_customerId selectedAddress=$_selectedAddress',
      );
      return null;
    }
    if (_isSubmitting) {
      debugPrint(
        '[CHECKOUT_PLACE_ORDER] Already submitting, ignoring duplicate',
      );
      return null;
    }
    debugPrint(
      '[CHECKOUT_PLACE_ORDER_START] customerId=$_customerId addressId=${_selectedAddress!.id}',
    );
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final orderId = await _checkoutService
          .placeOrder(
            customerId: _customerId!,
            addressId: _selectedAddress!.id!,
            promotionId: _selectedPromotion?.id,
            paymentMethod: _paymentMethod,
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException(
              '[CHECKOUT_PLACE_ORDER_TIMEOUT] Order placement timed out after 30s',
            ),
          );
      debugPrint('[CHECKOUT_PLACE_ORDER_DONE] orderId=$orderId');
      _cartItems = [];
      _subtotal = 0;
      _discountAmount = 0;
      _totalAmount = 0;
      _selectedPromotion = null;
      _isSubmitting = false;
      notifyListeners();
      return orderId;
    } catch (error, stackTrace) {
      debugPrint('[CHECKOUT_PLACE_ORDER_ERROR] $error');
      debugPrint('[CHECKOUT_PLACE_ORDER_STACK] $stackTrace');
      _errorMessage = error
          .toString()
          .replaceFirst('BusinessException: ', '')
          .replaceFirst('Exception: ', '');
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  void reset() {
    _cartItems = [];
    _addresses = [];
    _selectedAddress = null;
    _selectedPromotion = null;
    _paymentMethod = 'cash';
    _subtotal = 0;
    _discountAmount = 0;
    _totalAmount = 0;
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    _customerId = null;
  }
}
