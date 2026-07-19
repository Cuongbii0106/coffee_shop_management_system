import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

/// Customer Menu tab — browse all visible products with category filter + search.
class CustomerMenuScreen extends StatefulWidget {
  const CustomerMenuScreen({super.key});

  @override
  State<CustomerMenuScreen> createState() => _CustomerMenuScreenState();
}

class _CustomerMenuScreenState extends State<CustomerMenuScreen> {
  final ProductRepository _productRepo = ProductRepository();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  int? _selectedCategoryId; // null = All
  String _keyword = '';
  bool _isLoading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    debugPrint('[CUSTOMER_MENU_OPEN]');
    await _loadCategories();
    await _loadProducts();
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _productRepo.getVisibleCategories();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _loadProducts() async {
    final requestId = ++_requestId;
    debugPrint(
      '[CUSTOMER_MENU_LOAD_START] keyword=$_keyword categoryId=$_selectedCategoryId requestId=$requestId',
    );
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      List<ProductModel> results;
      if (_keyword.isNotEmpty) {
        results = await _productRepo.searchProducts(
          _keyword,
          categoryId: _selectedCategoryId,
        );
      } else if (_selectedCategoryId != null) {
        results = await _productRepo.getProductsByCategory(
          _selectedCategoryId!,
        );
      } else {
        results = await _productRepo.getAllVisibleProducts();
      }
      if (!mounted || requestId != _requestId) return;
      debugPrint('[CUSTOMER_MENU_LOAD_DONE] count=${results.length}');
      setState(() {
        _products = results;
        _isLoading = false;
      });
    } catch (e, stack) {
      if (!mounted || requestId != _requestId) return;
      debugPrint('[CUSTOMER_MENU_LOAD_ERROR] $e');
      debugPrint('[CUSTOMER_MENU_LOAD_STACK] $stack');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _keyword = v.trim();
      _loadProducts();
    });
  }

  void _onClearSearch() {
    _debounce?.cancel();
    _searchCtrl.clear();
    _keyword = '';
    _requestId++; // discard in-flight
    _loadProducts();
  }

  void _onCategorySelected(int? categoryId) {
    debugPrint('[CUSTOMER_MENU_CATEGORY] categoryId=$categoryId');
    _selectedCategoryId = categoryId;
    _requestId++;
    _loadProducts();
  }

  void _onProductTap(ProductModel p) {
    Navigator.pushNamed(context, '/product-detail', arguments: p.id);
  }

  void _onRetry() {
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildCategoryChips(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Text(
            'Menu',
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 200,
            height: 44,
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              style: AppTextStyles.input,
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: AppTextStyles.inputHint,
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                suffixIcon: _keyword.isNotEmpty
                    ? GestureDetector(
                        onTap: _onClearSearch,
                        child: const Icon(
                          Icons.close,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      )
                    : null,
                filled: true,
                fillColor: AppColors.input,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    if (_categories.isEmpty) return const SizedBox(height: 8);
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip('All', null, _selectedCategoryId == null),
          ..._categories.map(
            (c) => _chip(c.name, c.id, c.id == _selectedCategoryId),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, int? id, bool selected) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected ? AppColors.white : AppColors.text,
          ),
        ),
        selected: selected,
        onSelected: (_) => _onCategorySelected(id),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.card,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.destructive,
            ),
            const SizedBox(height: 12),
            Text(
              'Failed to load menu',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.destructive,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _error!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (_products.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.input,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.coffee_outlined,
                color: AppColors.textMuted,
                size: 44,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No products available',
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              _keyword.isNotEmpty
                  ? 'Try a different search.'
                  : 'Check back later.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.62,
        ),
        itemCount: _products.length,
        itemBuilder: (_, i) => _productCard(_products[i]),
      ),
    );
  }

  Widget _productCard(ProductModel p) {
    final price = p.effectivePrice;
    final hasPromo =
        p.promotionalPrice != null && p.promotionalPrice! < p.basePrice;
    return GestureDetector(
      onTap: () => _onProductTap(p),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: ProductImage(
                imagePath: p.imagePath,
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (hasPromo) ...[
                        Text(
                          '${(p.basePrice ~/ 1000)}k',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textMuted,
                            decoration: TextDecoration.lineThrough,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        '${(price ~/ 1000)}k',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (!p.isInStock)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.destructive.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Out of Stock',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.destructive,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
