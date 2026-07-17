import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

enum DrinkSize { s, m, l }

class Topping {
  final String name;
  Topping({required this.name});
}

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final String _productName = 'Hazelnut Cappuccino';
  final String _productDescription =
      'Rich espresso with velvety steamed milk, hazelnut syrup, and a dusting of cocoa powder.';
  final double _basePrice = 5.20;
  final double _rating = 4.6;
  final int _reviews = 248;
  final String _badge = 'Best Seller';
  final String _imageUrl =
      'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=800';
  final double _toppingPrice = 0.50;

  DrinkSize _selectedSize = DrinkSize.m;
  String _selectedSugar = 'Normal';
  String _selectedIce = 'Normal';
  final Set<String> _selectedToppings = {'Boba'};
  int _quantity = 1;
  bool _isFavorite = false;

  final List<Topping> _toppings = [
    Topping(name: 'Boba'),
    Topping(name: 'Jelly'),
    Topping(name: 'Pudding'),
    Topping(name: 'Coconut'),
  ];

  double get _sizeExtra {
    switch (_selectedSize) {
      case DrinkSize.s:
        return 0.0;
      case DrinkSize.m:
        return 0.50;
      case DrinkSize.l:
        return 1.00;
    }
  }

  double get _unitPrice =>
      _basePrice + _sizeExtra + (_selectedToppings.length * _toppingPrice);

  double get _totalPrice => _unitPrice * _quantity;

  String _getSizeLabel(DrinkSize size) {
    switch (size) {
      case DrinkSize.s:
        return '8oz';
      case DrinkSize.m:
        return '12oz';
      case DrinkSize.l:
        return '16oz';
    }
  }

  String? _getSizeExtraLabel(DrinkSize size) {
    if (size == DrinkSize.s) return null;
    return size == DrinkSize.m ? '+\$0.50' : '+\$1.00';
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void _onFavoriteToggle() {
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  void _onSizeSelected(DrinkSize size) {
    setState(() {
      _selectedSize = size;
    });
  }

  void _onSugarSelected(String sugar) {
    setState(() {
      _selectedSugar = sugar;
    });
  }

  void _onIceSelected(String ice) {
    setState(() {
      _selectedIce = ice;
    });
  }

  void _onToppingToggle(String topping) {
    setState(() {
      if (_selectedToppings.contains(topping)) {
        _selectedToppings.remove(topping);
      } else {
        _selectedToppings.add(topping);
      }
    });
  }

  void _onQuantityDecrease() {
    if (_quantity > 1) {
      setState(() {
        _quantity--;
      });
    }
  }

  void _onQuantityIncrease() {
    setState(() {
      _quantity++;
    });
  }

  void _onAddToCart() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Added to cart'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroImage(),
              _buildProductContent(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomCartBar(),
    );
  }

  Widget _buildHeroImage() {
    return SizedBox(
      height: 300,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            _imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: AppColors.muted,
                child: const Icon(
                  Icons.coffee,
                  size: 80,
                  color: AppColors.textMuted,
                ),
              );
            },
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
                      _badge,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFFF4B83F),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$_rating ($_reviews)',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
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

  Widget _buildProductContent() {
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
                child: Text(
                  _productName,
                  style: AppTextStyles.sectionTitle.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '\$${_basePrice.toStringAsFixed(2)}',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _productDescription,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          _buildSizeSelector(),
          const SizedBox(height: 18),
          _buildSugarSelector(),
          const SizedBox(height: 18),
          _buildIceSelector(),
          const SizedBox(height: 18),
          _buildToppingsSelector(),
        ],
      ),
    );
  }

  Widget _buildSizeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Size',
          style: AppTextStyles.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: DrinkSize.values.asMap().entries.map((entry) {
            final index = entry.key;
            final size = entry.value;
            final isSelected = size == _selectedSize;
            final extraLabel = _getSizeExtraLabel(size);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 2 ? 10 : 0),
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
                            color: isSelected ? AppColors.white : AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getSizeLabel(size),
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

  Widget _buildSugarSelector() {
    return _buildOptionChips(
      title: 'Sugar Level',
      options: const ['None', 'Less', 'Normal', 'Extra'],
      selected: _selectedSugar,
      onSelect: _onSugarSelected,
    );
  }

  Widget _buildIceSelector() {
    return _buildOptionChips(
      title: 'Ice Level',
      options: const ['No Ice', 'Less', 'Normal', 'Extra'],
      selected: _selectedIce,
      onSelect: _onIceSelected,
    );
  }

  Widget _buildOptionChips({
    required String title,
    required List<String> options,
    required String selected,
    required Function(String) onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: AppTextStyles.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
          ),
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
                    color:
                        isSelected ? AppColors.primary : AppColors.textMuted,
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

  Widget _buildToppingsSelector() {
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
              '(+\$${_toppingPrice.toStringAsFixed(2)} each)',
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
          children: _toppings.map((topping) {
            final isSelected = _selectedToppings.contains(topping.name);
            return GestureDetector(
              onTap: () => _onToppingToggle(topping.name),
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
                      topping.name,
                      style: AppTextStyles.labelMedium.copyWith(
                        color:
                            isSelected ? AppColors.primary : AppColors.textMuted,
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

  Widget _buildBottomCartBar() {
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
                    onPressed: _onAddToCart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Add to Cart · \$${_totalPrice.toStringAsFixed(2)}',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontSize: 15,
                        color: AppColors.white,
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

