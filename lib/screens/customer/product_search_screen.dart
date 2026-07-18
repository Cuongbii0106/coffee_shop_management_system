import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key});

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _query = '';
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Coffee', 'Tea', 'Cold Brew', 'Bakery'];

  final List<String> _recentSearches = [
    'Hazelnut Cappuccino',
    'Vanilla Cold Brew',
    'Matcha Latte',
  ];

  final List<String> _popularSearches = [
    'Classic Latte',
    'Caramel Frappe',
    'Espresso',
    'Croissant',
    'Iced Americano',
  ];

  final List<_SearchProduct> _allProducts = const [
    _SearchProduct(
      name: 'Classic Latte',
      rating: 4.8,
      price: 4.50,
      badge: 'Best Seller',
      category: 'Coffee',
      imageUrl:
          'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400',
    ),
    _SearchProduct(
      name: 'Hazelnut Cappuccino',
      rating: 4.6,
      price: 5.20,
      badge: 'New',
      category: 'Coffee',
      imageUrl:
          'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=400',
    ),
    _SearchProduct(
      name: 'Vanilla Cold Brew',
      rating: 4.9,
      price: 5.80,
      badge: 'Popular',
      category: 'Cold Brew',
      imageUrl:
          'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=400',
    ),
    _SearchProduct(
      name: 'Caramel Frappe',
      rating: 4.5,
      price: 6.00,
      badge: 'Popular',
      category: 'Coffee',
      imageUrl:
          'https://images.unsplash.com/photo-1578314675249-a6910f80cc39?w=400',
    ),
    _SearchProduct(
      name: 'Matcha Latte',
      rating: 4.7,
      price: 5.50,
      category: 'Tea',
      imageUrl:
          'https://images.unsplash.com/photo-1536256263959-770b48d82b0a?w=400',
    ),
    _SearchProduct(
      name: 'Iced Americano',
      rating: 4.4,
      price: 3.80,
      category: 'Coffee',
      imageUrl:
          'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=400',
    ),
    _SearchProduct(
      name: 'Earl Grey Tea',
      rating: 4.3,
      price: 3.50,
      category: 'Tea',
      imageUrl:
          'https://images.unsplash.com/photo-1594631252845-29fc4cc8cf8a?w=400',
    ),
    _SearchProduct(
      name: 'Salted Caramel Cold Brew',
      rating: 4.9,
      price: 6.50,
      badge: 'Trending',
      category: 'Cold Brew',
      imageUrl:
          'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400',
    ),
    _SearchProduct(
      name: 'Butter Croissant',
      rating: 4.6,
      price: 3.20,
      category: 'Bakery',
      imageUrl:
          'https://images.unsplash.com/photo-1555507036-ab1f4038024a?w=400',
    ),
    _SearchProduct(
      name: 'Chocolate Muffin',
      rating: 4.2,
      price: 3.80,
      category: 'Bakery',
      imageUrl:
          'https://images.unsplash.com/photo-1607958996333-41aef7caefaa?w=400',
    ),
  ];

  List<_SearchProduct> get _filteredProducts {
    var results = _allProducts;
    if (_selectedFilter != 'All') {
      results =
          results.where((p) => p.category == _selectedFilter).toList();
    }
    if (_query.isNotEmpty) {
      results = results
          .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
          .toList();
    }
    return results;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void _onFilterSelected(String filter) {
    setState(() => _selectedFilter = filter);
  }

  void _onProductTap(_SearchProduct product) {
    Navigator.pushNamed(context, '/product-detail');
  }

  void _onClearSearch() {
    setState(() {
      _searchController.clear();
      _query = '';
    });
    _searchFocusNode.unfocus();
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value);
  }

  @override
  Widget build(BuildContext context) {
    final showResults = _query.isNotEmpty || _selectedFilter != 'All';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchHeader(),
            _buildFilterChips(),
            Expanded(
              child: showResults
                  ? _buildSearchResults()
                  : _buildSuggestions(),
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
              child:
                  const Icon(Icons.arrow_back, color: AppColors.text, size: 22),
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
                focusNode: _searchFocusNode,
                autofocus: true,
                style: AppTextStyles.input,
                onChanged: _onSearchChanged,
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
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = filter == _selectedFilter;
          return GestureDetector(
            onTap: () => _onFilterSelected(filter),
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

  Widget _buildSearchResults() {
    if (_filteredProducts.isEmpty) {
      return _buildEmptyResults();
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemCount: _filteredProducts.length,
      itemBuilder: (context, index) {
        return _buildProductCard(_filteredProducts[index]);
      },
    );
  }

  Widget _buildProductCard(_SearchProduct product) {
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
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: Image.network(
                    product.imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        width: double.infinity,
                        color: AppColors.muted,
                        child: const Icon(Icons.coffee,
                            size: 44, color: AppColors.textMuted),
                      );
                    },
                  ),
                ),
                if (product.badge != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        product.badge!,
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star,
                          color: AppColors.accent, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        product.rating.toString(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '\$${product.price.toStringAsFixed(2)}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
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

  Widget _buildEmptyResults() {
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
            'No Results Found',
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different search term or\nbrowse by category.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          if (_recentSearches.isNotEmpty) ...[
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
                  onTap: () {
                    setState(() => _recentSearches.clear());
                  },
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
            ..._recentSearches.map((search) => _buildSuggestionTile(
                  search,
                  Icons.history,
                  onTap: () {
                    _searchController.text = search;
                    setState(() => _query = search);
                  },
                )),
            const SizedBox(height: 24),
          ],
          Text(
            'Popular Searches',
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._popularSearches.map((search) => _buildSuggestionTile(
                search,
                Icons.trending_up,
                onTap: () {
                  _searchController.text = search;
                  setState(() => _query = search);
                },
              )),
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
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.text,
                ),
              ),
            ),
            const Icon(Icons.north_west,
                size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _SearchProduct {
  final String name;
  final double rating;
  final double price;
  final String? badge;
  final String category;
  final String imageUrl;

  const _SearchProduct({
    required this.name,
    required this.rating,
    required this.price,
    this.badge,
    required this.category,
    required this.imageUrl,
  });
}
