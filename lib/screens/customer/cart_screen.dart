import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../data/models/cart_item_detail_model.dart';
import '../../providers/cart_provider.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _checkoutInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _guardAndLoad());
  }

  Future<void> _guardAndLoad() async {
    final cid = await SessionManager.getCustomerId();
    debugPrint('[CART_GUARD] customerId=$cid');
    if (cid == null) {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
      return;
    }
    if (mounted) {
      final cartProvider = context.read<CartProvider>();
      if (cartProvider.customerId == null) {
        debugPrint('[CART_GUARD] Initializing CartProvider for $cid');
        await cartProvider.initializeForCustomer(cid);
      } else {
        debugPrint(
          '[CART_GUARD] Reloading cart for customer ${cartProvider.customerId}',
        );
        await cartProvider.loadCart();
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

  void _onCheckout() {
    debugPrint('[CHECKOUT_NAVIGATE] Checkout button pressed');

    // ── Double-tap guard ─────────────────────────────────────────────
    if (_checkoutInProgress) {
      debugPrint('[CHECKOUT_NAVIGATE] Already navigating, ignoring double-tap');
      return;
    }

    final cartProvider = context.read<CartProvider>();

    // ── Validate cart state ──────────────────────────────────────────
    if (cartProvider.items.isEmpty) {
      debugPrint('[CHECKOUT_NAVIGATE] Cart is empty, cannot checkout');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your cart is empty.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (cartProvider.hasUnavailableItem) {
      debugPrint(
        '[CHECKOUT_NAVIGATE] Cart has unavailable items, cannot checkout',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please remove unavailable items before checkout.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (cartProvider.customerId == null) {
      debugPrint('[CHECKOUT_NAVIGATE] No customer ID, redirecting to login');
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    _checkoutInProgress = true;
    debugPrint('[CHECKOUT_NAVIGATE] Navigating to /checkout');

    // Navigate and reset guard when screen returns
    Navigator.pushNamed(context, '/checkout').then((_) {
      debugPrint('[CHECKOUT_NAVIGATE] Returned from checkout');
      _checkoutInProgress = false;
      // Reload cart to reflect any changes (e.g., cleared after order)
      if (mounted) {
        context.read<CartProvider>().loadCart();
      }
    });
  }

  Future<void> _onIncrease(CartItemDetailModel detail) async {
    final cartProvider = context.read<CartProvider>();
    await cartProvider.increaseQuantity(detail.cartItem.id!);
  }

  Future<void> _onDecrease(CartItemDetailModel detail) async {
    if (detail.cartItem.quantity <= 1) return;
    final cartProvider = context.read<CartProvider>();
    await cartProvider.decreaseQuantity(detail.cartItem.id!);
  }

  void _onDelete(CartItemDetailModel detail) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delete_outline,
                color: AppColors.destructive,
                size: 40,
              ),
              const SizedBox(height: 16),
              Text(
                'Remove Item',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Remove this item from your cart?',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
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
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await context.read<CartProvider>().removeItem(
                          detail.cartItem.id!,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.destructive,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Remove'),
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
    final cartProvider = context.watch<CartProvider>();
    final items = cartProvider.items;
    final isEmpty = items.isEmpty;

    if (cartProvider.isLoading && isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: isEmpty
            ? _buildEmptyCart()
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 140),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(cartProvider.itemCount),
                    const SizedBox(height: 20),
                    ...items.map(
                      (detail) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildCartItemCard(detail),
                      ),
                    ),
                    _buildOrderSummaryCard(cartProvider),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: isEmpty ? null : _buildCheckoutBar(cartProvider),
    );
  }

  Widget _buildHeader(int itemCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: _onBack,
          child: Container(
            width: 48,
            height: 48,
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
        Text(
          'My Cart',
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$itemCount items',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartItemCard(CartItemDetailModel detail) {
    final item = detail.cartItem;
    final lineTotal = detail.lineTotal;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: detail.isAvailable
            ? null
            : Border.all(color: AppColors.destructive, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ProductImage(
                  imagePath: detail.productImagePath,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            detail.productName,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _onDelete(detail),
                          child: const Icon(
                            Icons.delete_outline,
                            color: AppColors.destructive,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.sizeName} · ${item.sugarLevel} sugar · ${item.iceLevel} ice',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (detail.toppings.isNotEmpty)
                      Text(
                        detail.toppings.map((t) => t.toppingName).join(', '),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (!detail.isAvailable)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.destructive.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Unavailable',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.destructive,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(lineTotal ~/ 1000)}k',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              if (detail.isAvailable) _buildQuantityControl(detail),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityControl(CartItemDetailModel detail) {
    final item = detail.cartItem;
    return Row(
      children: [
        GestureDetector(
          onTap: () => _onDecrease(detail),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: item.quantity > 1 ? AppColors.primary : AppColors.muted,
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.remove,
              color: item.quantity > 1
                  ? AppColors.primary
                  : AppColors.textMuted.withValues(alpha: 0.5),
              size: 18,
            ),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${item.quantity}',
            textAlign: TextAlign.center,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _onIncrease(detail),
          child: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: AppColors.white, size: 18),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummaryCard(CartProvider cartProvider) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSummaryRow('Subtotal', '${(cartProvider.subtotal ~/ 1000)}k'),
          const SizedBox(height: 10),
          _buildSummaryRow(
            'Discount',
            'at Checkout',
            valueColor: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          _buildSummaryRow(
            'Delivery Fee',
            'at Checkout',
            valueColor: AppColors.textMuted,
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.muted, height: 1),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${(cartProvider.subtotal ~/ 1000)}k',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (cartProvider.hasUnavailableItem) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber,
                    color: AppColors.destructive,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Some items are unavailable. Please remove them before checkout.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.destructive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
        Text(
          value,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.text,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutBar(CartProvider cartProvider) {
    final disabled =
        cartProvider.items.isEmpty || cartProvider.hasUnavailableItem;
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 60,
        child: ElevatedButton(
          onPressed: disabled ? null : _onCheckout,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            disabledBackgroundColor: AppColors.muted,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Text(
            'Checkout · ${(cartProvider.subtotal ~/ 1000)}k',
            style: AppTextStyles.button.copyWith(
              fontSize: 17,
              color: AppColors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          _buildHeader(0),
          const SizedBox(height: 80),
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.input,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your cart is empty',
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your favorite drinks to get started.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/home');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Text('Back to Menu', style: AppTextStyles.button),
            ),
          ),
        ],
      ),
    );
  }
}
