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
    _customerId = customerId;
    _isLoading = true;
    notifyListeners();
    try {
      final fee = await _settingsRepo.getInt('delivery_fee', fallback: 15000);
      _deliveryFeeAmount = fee ?? 15000;
      _cartItems = await _cartRepo.getCartItemDetails(customerId);
      _addresses = await _addressRepo.getByCustomerId(customerId);
      _subtotal = await _cartRepo.getCartSubtotal(customerId);
      // Select default or first
      _selectedAddress = _addresses.isNotEmpty
          ? (_addresses.firstWhere(
              (a) => a.isDefault,
              orElse: () => _addresses.first,
            ))
          : null;
      _recalculate();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load checkout data.';
    } finally {
      _isLoading = false;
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
    if (_customerId == null || _selectedAddress == null) return null;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final orderId = await _checkoutService.placeOrder(
        customerId: _customerId!,
        addressId: _selectedAddress!.id!,
        promotionId: _selectedPromotion?.id,
        paymentMethod: _paymentMethod,
      );
      _cartItems = [];
      _subtotal = 0;
      _discountAmount = 0;
      _totalAmount = 0;
      _selectedPromotion = null;
      _isSubmitting = false;
      notifyListeners();
      return orderId;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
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
