import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../data/models/product_model.dart';
import '../../data/models/product_size_model.dart';
import '../../data/repositories/product_repository.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/review_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ProductRepository _productRepo = ProductRepository();

  ProductDetailAggregate? _detail;
  bool _isLoading = true;
  String? _loadError;

  ProductSizeModel? _selectedSize;
  String _selectedSugar = 'Normal';
  String _selectedIce = 'Normal';
  final Set<int> _selectedToppingIds = {};
  int _quantity = 1;
  bool _isFavorite = false;

  // Constants matching the spec
  static const List<String> sugarOptions = ['None', 'Less', 'Normal', 'Extra'];
  static const List<String> iceOptions = ['No Ice', 'Less', 'Normal', 'Extra'];

  int get _sizeExtra => _selectedSize?.extraPrice ?? 0;

  int get _toppingTotal =>
      _detail?.toppings
          .where((t) => _selectedToppingIds.contains(t.id))
          .fold<int>(0, (sum, t) => sum + t.price) ??
      0;

  int get _unitPrice =>
      (_detail?.product.effectivePrice ?? 0) + _sizeExtra + _toppingTotal;

  int get _totalPrice => _unitPrice * _quantity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final productId = args is int ? args : null;
      if (productId != null) {
        _loadProduct(productId);
      } else {
        setState(() {
          _isLoading = false;
          _loadError = 'Product not found.';
        });
      }
    });
  }

  Future<void> _loadProduct(int productId) async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final detail = await _productRepo.getProductDetail(productId);
      if (!mounted) return;
      if (detail == null) {
        setState(() {
          _isLoading = false;
          _loadError = 'Product not available.';
        });
        return;
      }
      setState(() {
        _detail = detail;
        _selectedSize = detail.sizes.isNotEmpty ? detail.sizes.first : null;
        _isLoading = false;
      });
      // Load real rating from feedbacks
      if (mounted) {
        context.read<ReviewProvider>().loadProductRatingSummary(productId);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Failed to load product.';
        });
      }
    }
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void _onFavoriteToggle() {
    setState(() => _isFavorite = !_isFavorite);
  }

  void _onSizeSelected(ProductSizeModel size) {
    setState(() => _selectedSize = size);
  }

  void _onToppingToggle(int toppingId) {
    setState(() {
      if (_selectedToppingIds.contains(toppingId)) {
        _selectedToppingIds.remove(toppingId);
      } else {
        _selectedToppingIds.add(toppingId);
      }
    });
  }

  void _onQuantityDecrease() {
    if (_quantity > 1) setState(() => _quantity--);
  }

  void _onQuantityIncrease() {
    setState(() => _quantity++);
  }

  Future<void> _onAddToCart() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      _showLoginRequiredDialog();
      return;
    }

    final cartProvider = context.read<CartProvider>();
    // Ensure CartProvider is initialized for this customer
    if (cartProvider.customerId == null) {
      await cartProvider.initializeForCustomer(auth.currentUser!.id);
    }

    final size = _selectedSize;
    if (size == null || size.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a size.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final product = _detail?.product;
    if (product == null) return;

    setState(() => _isLoading = true);
    try {
      final success = await cartProvider.addToCart(
        productId: product.id!,
        sizeId: size.id!,
        sugarLevel: _selectedSugar,
        iceLevel: _selectedIce,
        toppingIds: _selectedToppingIds.toList(),
        quantity: _quantity,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Added to cart!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                cartProvider.errorMessage ?? 'Failed to add to cart.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.destructive,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (e, stack) {
      debugPrint('Add to Cart failure: $e');
      debugPrintStack(stackTrace: stack);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${e.toString().replaceFirst('Exception: ', '')}'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.destructive,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  void _showLoginRequiredDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.login, size: 48, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                'Login Required',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please log in to add items to your cart.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.muted),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.pushNamed(context, '/login');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Login'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null || _detail == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: AppColors.destructive,
                ),
                const SizedBox(height: 16),
                Text(
                  _loadError ?? 'Product not found.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.destructive,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _onBack,
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final product = _detail!.product;
    final hasPromo =
        product.promotionalPrice != null &&
        product.promotionalPrice! < product.basePrice;

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroImage(product),
              _buildProductContent(product, hasPromo),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(product),
    );
  }

  // ── Hero Image ───────────────────────────────────────────────────────

  Widget _buildHeroImage(ProductModel product) {
    return SizedBox(
      height: 300,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ProductImage(
            imagePath: product.imagePath,
            fit: BoxFit.cover,
            width: double.infinity,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.3),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildHeaderButtons(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  if (product.isBestSeller || product.isFeatured)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        product.isBestSeller ? 'Best Seller' : 'Featured',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (product.isOutOfStock) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.destructive.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Out of Stock',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  color: Colors.black.withValues(alpha: 0.1),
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
        GestureDetector(
          onTap: _onFavoriteToggle,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? AppColors.destructive : AppColors.text,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  // ── Product Content ──────────────────────────────────────────────────

  Widget _buildProductContent(ProductModel product, bool hasPromo) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTextStyles.sectionTitle.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    if (_detail!.categoryName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _detail!.categoryName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (hasPromo)
                    Text(
                      '${(product.basePrice ~/ 1000)}k',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    '${(product.effectivePrice ~/ 1000)}k',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (product.description != null) ...[
            const SizedBox(height: 8),
            Text(
              product.description!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildRatingRow(product),
          if (_detail!.sizes.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildSizeSelector(),
          ],
          const SizedBox(height: 18),
          _buildSugarSelector(),
          const SizedBox(height: 18),
          _buildIceSelector(),
          if (_detail!.toppings.isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildToppingsSelector(),
          ],
        ],
      ),
    );
  }

  // ── Rating Row ───────────────────────────────────────────────────────

  Widget _buildRatingRow(ProductModel product) {
    final rp = context.watch<ReviewProvider>();
    final summary = rp.ratingSummary;
    return Row(
      children: [
        const Icon(Icons.star, color: Color(0xFFF4B83F), size: 18),
        const SizedBox(width: 6),
        Text(
          summary != null && summary.reviewCount > 0
              ? '${summary.averageRating.toStringAsFixed(1)} (${summary.reviewCount} reviews)'
              : 'No reviews yet',
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ── Size Selector ────────────────────────────────────────────────────

  Widget _buildSizeSelector() {
    final sizes = _detail!.sizes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Size',
          style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: sizes.asMap().entries.map((entry) {
            final index = entry.key;
            final size = entry.value;
            final isSelected = size.id == _selectedSize?.id;
            final extraLabel = size.extraPrice > 0
                ? '+${size.extraPrice ~/ 1000}k'
                : null;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index < sizes.length - 1 ? 10 : 0,
                ),
                child: GestureDetector(
                  onTap: () => _onSizeSelected(size),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: isSelected
                          ? null
                          : Border.all(color: AppColors.muted, width: 1.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          size.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? AppColors.white
                                : AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          size.name == 'M' ? '12oz' : '16oz',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isSelected
                                ? AppColors.white
                                : AppColors.textMuted,
                          ),
                        ),
                        if (extraLabel != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            extraLabel,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10,
                              color: isSelected
                                  ? AppColors.white
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Sugar / Ice Chips ────────────────────────────────────────────────

  Widget _buildSugarSelector() {
    return _buildOptionChips(
      'Sugar Level',
      sugarOptions,
      _selectedSugar,
      (v) => setState(() => _selectedSugar = v),
    );
  }

  Widget _buildIceSelector() {
    return _buildOptionChips(
      'Ice Level',
      iceOptions,
      _selectedIce,
      (v) => setState(() => _selectedIce = v),
    );
  }

  Widget _buildOptionChips(
    String title,
    List<String> options,
    String selected,
    Function(String) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = option == selected;
            return GestureDetector(
              onTap: () => onSelect(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accent.withValues(alpha: 0.2)
                      : AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.accent : AppColors.muted,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  option,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Toppings ─────────────────────────────────────────────────────────

  Widget _buildToppingsSelector() {
    final toppings = _detail!.toppings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              'Toppings',
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '(+price each)',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: toppings.map((topping) {
            final isSelected = _selectedToppingIds.contains(topping.id);
            return GestureDetector(
              onTap: () => _onToppingToggle(topping.id!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accent.withValues(alpha: 0.25)
                      : AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.accent : AppColors.muted,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) ...[
                      const Icon(
                        Icons.check,
                        color: AppColors.primary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '${topping.name} (+${topping.price ~/ 1000}k)',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Bottom Bar ───────────────────────────────────────────────────────

  Widget _buildBottomBar(ProductModel product) {
    final disabled = product.isOutOfStock;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.input,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: _onQuantityDecrease,
                      child: Container(
                        width: 40,
                        height: 44,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.remove,
                          color: _quantity > 1
                              ? AppColors.primary
                              : AppColors.textMuted.withValues(alpha: 0.5),
                          size: 18,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 30,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _onQuantityIncrease,
                      child: Container(
                        width: 40,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: AppColors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: disabled ? null : _onAddToCart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor: AppColors.muted,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      disabled
                          ? 'Out of Stock'
                          : 'Add to Cart · ${(_totalPrice ~/ 1000)}k',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontSize: 15,
                        color: disabled ? AppColors.textMuted : AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
