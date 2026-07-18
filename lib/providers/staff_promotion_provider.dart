import 'package:flutter/material.dart';
import '../data/models/promotion_model.dart';
import '../data/repositories/staff_promotion_repository.dart';
import '../domain/services/staff_promotion_service.dart';

class StaffPromotionProvider extends ChangeNotifier {
  final StaffPromotionRepository _repo = StaffPromotionRepository();
  final StaffPromotionService _service = StaffPromotionService();

  List<PromotionModel> _promotions = [];
  String _filter = 'active';
  String _keyword = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  int? _employeeId;

  List<PromotionModel> get promotions => List.unmodifiable(_promotions);
  String get filter => _filter;
  String get keyword => _keyword;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> initForEmployee(int eid) async {
    _employeeId = eid;
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _promotions = await _repo.getAll(status: _filter, keyword: _keyword);
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setFilter(String f) {
    _filter = f;
    load();
  }

  void setKeyword(String k) {
    _keyword = k;
    load();
  }

  Future<int?> create({
    required String code,
    required String title,
    String? desc,
    required String type,
    required int value,
    int minOrder = 0,
    int? maxDiscount,
    required DateTime start,
    required DateTime end,
    int? limit,
    bool active = true,
  }) async {
    if (_employeeId == null) return null;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final id = await _service.createPromotion(
        employeeId: _employeeId!,
        code: code,
        title: title,
        description: desc,
        discountType: type,
        discountValue: value,
        minOrderValue: minOrder,
        maxDiscount: maxDiscount,
        startAt: start,
        endAt: end,
        usageLimit: limit,
        active: active,
      );
      await load();
      _isSaving = false;
      notifyListeners();
      return id;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> update({
    required int id,
    required String code,
    required String title,
    String? desc,
    required String type,
    required int value,
    int minOrder = 0,
    int? maxDiscount,
    required DateTime start,
    required DateTime end,
    int? limit,
    bool active = true,
  }) async {
    if (_employeeId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updatePromotion(
        employeeId: _employeeId!,
        promotionId: id,
        code: code,
        title: title,
        description: desc,
        discountType: type,
        discountValue: value,
        minOrderValue: minOrder,
        maxDiscount: maxDiscount,
        startAt: start,
        endAt: end,
        usageLimit: limit,
        active: active,
      );
      await load();
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleActive(int promotionId) async {
    if (_employeeId == null) return false;
    try {
      final promo = _promotions.firstWhere((p) => p.id == promotionId);
      await _service.setActive(
        employeeId: _employeeId!,
        promotionId: promotionId,
        active: !promo.isActive,
      );
      await load();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }

  void reset() {
    _promotions = [];
    _filter = 'active';
    _keyword = '';
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _employeeId = null;
    notifyListeners();
  }
}
