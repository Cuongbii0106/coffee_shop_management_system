import 'package:flutter/material.dart';
import '../data/models/category_model.dart';
import '../data/models/topping_model.dart';
import '../data/repositories/staff_menu_repository.dart';
import '../domain/services/staff_menu_service.dart';

class StaffMenuProvider extends ChangeNotifier {
  final StaffMenuRepository _repo = StaffMenuRepository();
  final StaffMenuService _service = StaffMenuService();

  List<CategoryModel> _categories = [];
  List<Map<String, dynamic>> _products = [];
  List<ToppingModel> _allToppings = [];
  Map<String, dynamic>? _selectedProductDetail;
  List<Map<String, String>> _editSizes = [];
  List<int> _editToppingIds = [];
  int? _selectedCategoryId;
  String _selectedStatus = 'all';
  String _keyword = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  int? _employeeId;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<Map<String, dynamic>> get products => List.unmodifiable(_products);
  List<ToppingModel> get allToppings => List.unmodifiable(_allToppings);
  Map<String, dynamic>? get selectedProductDetail => _selectedProductDetail;
  List<Map<String, String>> get editSizes => List.unmodifiable(_editSizes);
  List<int> get editToppingIds => List.unmodifiable(_editToppingIds);
  int? get selectedCategoryId => _selectedCategoryId;
  String get selectedStatus => _selectedStatus;
  String get keyword => _keyword;
  set keyword(String v) => _keyword = v;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> initForEmployee(int eid) async {
    _employeeId = eid;
    await Future.wait([loadCategories(), loadProducts(), _loadToppings()]);
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _repo.getAllCategoriesForStaff();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();
    try {
      _products = await _repo.getAllForStaff(
        categoryId: _selectedCategoryId,
        status: _selectedStatus,
        keyword: _keyword,
      );
    } catch (e) {
      _error = 'Failed to load products.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadToppings() async {
    try {
      _allToppings = await _repo.getAllToppings();
      notifyListeners();
    } catch (_) {}
  }

  void setFilter({int? categoryId, String? status}) {
    _selectedCategoryId = categoryId;
    _selectedStatus = status ?? 'all';
    loadProducts();
  }

  Future<void> loadProductDetail(int productId) async {
    try {
      _selectedProductDetail = await _repo.getProductDetailForStaff(productId);
      _editToppingIds = await _repo.getToppingIds(productId);
      final sizes = await _repo.getSizes(productId);
      _editSizes = sizes
          .map((s) => {'name': s.name, 'price': s.extraPrice.toString()})
          .toList();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load product.';
    }
  }

  // ── Category mutations ────────────────────────────────────────────────

  Future<bool> createCategory(String name) async {
    if (_employeeId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.createCategory(employeeId: _employeeId!, name: name);
      await loadCategories();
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

  Future<bool> updateCategory(CategoryModel cat) async {
    if (_employeeId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updateCategory(employeeId: _employeeId!, cat: cat);
      await loadCategories();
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

  Future<bool> changeCategoryStatus(int categoryId, String newStatus) async {
    if (_employeeId == null) return false;
    try {
      await _service.changeCategoryStatus(
        employeeId: _employeeId!,
        categoryId: categoryId,
        newStatus: newStatus,
      );
      await loadCategories();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }

  // ── Product mutations ─────────────────────────────────────────────────

  Future<int?> createProduct({
    required String name,
    String? desc,
    String? img,
    required int catId,
    required int base,
    int? promo,
    bool best = false,
    bool feat = false,
    required List<Map<String, String>> sizes,
    required List<int> toppings,
  }) async {
    if (_employeeId == null) return null;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final id = await _service.createProduct(
        employeeId: _employeeId!,
        name: name,
        description: desc,
        imagePath: img,
        categoryId: catId,
        basePrice: base,
        promotionalPrice: promo,
        isBestSeller: best,
        isFeatured: feat,
        sizes: sizes,
        toppingIds: toppings,
      );
      await loadProducts();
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

  Future<bool> updateProduct({
    required int productId,
    required String name,
    String? desc,
    String? img,
    required int catId,
    required int base,
    int? promo,
    bool best = false,
    bool feat = false,
    required List<Map<String, String>> sizes,
    required List<int> toppings,
  }) async {
    if (_employeeId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updateProduct(
        employeeId: _employeeId!,
        productId: productId,
        name: name,
        description: desc,
        imagePath: img,
        categoryId: catId,
        basePrice: base,
        promotionalPrice: promo,
        isBestSeller: best,
        isFeatured: feat,
        sizes: sizes,
        toppingIds: toppings,
      );
      await loadProducts();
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

  Future<bool> toggleAvailability(int productId, bool inStock) async {
    if (_employeeId == null) return false;
    try {
      await _service.changeAvailability(
        employeeId: _employeeId!,
        productId: productId,
        inStock: inStock,
      );
      await loadProducts();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }

  Future<bool> discontinueProduct(int productId) async {
    if (_employeeId == null) return false;
    try {
      await _service.discontinueProduct(
        employeeId: _employeeId!,
        productId: productId,
      );
      await loadProducts();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }

  void reset() {
    _categories = [];
    _products = [];
    _allToppings = [];
    _selectedProductDetail = null;
    _editSizes = [];
    _editToppingIds = [];
    _selectedCategoryId = null;
    _selectedStatus = 'all';
    _keyword = '';
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _employeeId = null;
    notifyListeners();
  }
}
