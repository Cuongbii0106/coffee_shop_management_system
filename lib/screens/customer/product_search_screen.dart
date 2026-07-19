import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/recent_search_repository.dart';

class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key});

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final ProductRepository _productRepo = ProductRepository();
  final RecentSearchRepository _recentRepo = RecentSearchRepository();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  List<CategoryModel> _categories = [];
  List<ProductModel> _results = [];
  List<Map<String, dynamic>> _recentSearches = [];
  int? _selectedCategoryId; // null = All
  String _query = '';
  bool _isSearching = false;
  int? _customerId;
  int _requestId = 0; // generation counter — discards stale responses

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final cats = await _productRepo.getVisibleCategories();
    final cid = await SessionManager.getCustomerId();
    List<Map<String, dynamic>> recents = [];
    if (cid != null) {
      recents = await _recentRepo.getRecentSearches(cid);
    }
    if (mounted) {
      setState(() {
        _categories = cats;
        _customerId = cid;
        _recentSearches = recents;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    setState(() => _query = value);
    if (value.trim().isEmpty) {
      setState(() {
        _results = [];
        _isSearching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _performSearch(value.trim());
    });
  }

  Future<void> _performSearch(String keyword) async {
    if (keyword.isEmpty) return;
    final normalized = keyword.trim();
    final requestId = ++_requestId; // capture current generation
    debugPrint('[PRODUCT_SEARCH_INPUT] raw=$keyword');
    debugPrint(
      '[PRODUCT_SEARCH_NORMALIZED] keyword=$normalized requestId=$requestId',
    );
    debugPrint(
      '[PRODUCT_SEARCH_QUERY_START] keyword=$normalized categoryId=$_selectedCategoryId',
    );
    setState(() => _isSearching = true);
    try {
      final results = await _productRepo.searchProducts(
        normalized,
        categoryId: _selectedCategoryId,
      );
      if (!mounted) return;
      // Discard stale results if a newer request has started
      if (requestId != _requestId) {
        debugPrint(
          '[PRODUCT_SEARCH_STALE] requestId=$requestId current=$_requestId — discarding',
        );
        return;
      }
      debugPrint('[PRODUCT_SEARCH_QUERY_DONE] count=${results.length}');
      setState(() {
        _results = results;
        _isSearching = false;
      });
    } catch (error, stackTrace) {
      if (!mounted) return;
      if (requestId != _requestId) return;
      debugPrint('[PRODUCT_SEARCH_ERROR] $error');
      debugPrint('[PRODUCT_SEARCH_STACK] $stackTrace');
      setState(() => _isSearching = false);
    }
  }

  void _onSubmitSearch(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    _performSearch(trimmed);
    if (_customerId != null) {
      await _recentRepo.addRecentSearch(_customerId!, trimmed);
      final recents = await _recentRepo.getRecentSearches(_customerId!);
      if (mounted) setState(() => _recentSearches = recents);
    }
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _results = [];
      _isSearching = false;
    });
  }

  Future<void> _onClearRecent() async {
    if (_customerId == null) return;
    await _recentRepo.clearRecentSearches(_customerId!);
    if (mounted) setState(() => _recentSearches = []);
  }

  void _onFilterSelected(int? categoryId) {
    setState(() => _selectedCategoryId = categoryId);
    if (_query.trim().isNotEmpty) {
      _performSearch(_query.trim());
    }
  }

  void _onProductTap(ProductModel product) {
    Navigator.pushNamed(context, '/product-detail', arguments: product.id);
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  bool get _showResults => _query.isNotEmpty || _selectedCategoryId != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchHeader(),
            _buildFilterChips(),
            Expanded(
              child: _showResults ? _buildResults() : _buildSuggestions(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: _onBack,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back,
                color: AppColors.text,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.input,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: AppTextStyles.input,
                onChanged: _onSearchChanged,
                onSubmitted: _onSubmitSearch,
                decoration: InputDecoration(
                  hintText: 'Search drinks, pastries...',
                  hintStyle: AppTextStyles.inputHint,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? GestureDetector(
                          onTap: _onClearSearch,
                          child: const Icon(
                            Icons.close,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final filter = isAll ? 'All' : _categories[index - 1].name;
          final catId = isAll ? null : _categories[index - 1].id;
          final isSelected = catId == _selectedCategoryId;
          return GestureDetector(
            onTap: () => _onFilterSelected(catId),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: isSelected
                    ? null
                    : Border.all(color: AppColors.muted, width: 1),
              ),
              child: Center(
                child: Text(
                  filter,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isSelected ? AppColors.white : AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResults() {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.input,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off,
                color: AppColors.textMuted,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No products found matching your keyword.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.65,
      ),
      itemCount: _results.length,
      itemBuilder: (context, index) => _buildProductCard(_results[index]),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    final effPrice = product.effectivePrice;
    final hasPromo =
        product.promotionalPrice != null &&
        product.promotionalPrice! < product.basePrice;

    return GestureDetector(
      onTap: () => _onProductTap(product),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: ProductImage(
                    imagePath: product.imagePath,
                    height: 105,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                if (product.isBestSeller)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Best Seller',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (hasPromo) ...[
                        Text(
                          '${(product.basePrice ~/ 1000)}k',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textMuted,
                            decoration: TextDecoration.lineThrough,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        '${(effPrice ~/ 1000)}k',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_recentSearches.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                GestureDetector(
                  onTap: _onClearRecent,
                  child: Text(
                    'Clear All',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._recentSearches.map(
              (s) => _buildSuggestionTile(
                s['keyword'] as String,
                Icons.history,
                onTap: () {
                  final kw = s['keyword'] as String;
                  _searchController.text = kw;
                  _onSubmitSearch(kw);
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSuggestionTile(
    String text,
    IconData icon, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textMuted),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.text),
              ),
            ),
            const Icon(Icons.north_west, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
