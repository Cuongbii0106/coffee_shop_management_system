import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../providers/cart_provider.dart';
import '../../providers/checkout_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    debugPrint('[CHECKOUT_NAVIGATE] CheckoutScreen opened');
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeCheckout());
  }

  Future<void> _initializeCheckout() async {
    if (_initialized) {
      debugPrint('[CHECKOUT_INIT] Already initialized, skipping');
      return;
    }
    _initialized = true;

    try {
      debugPrint('[CHECKOUT_INIT_START]');

      // ── Verify customer session ────────────────────────────────────
      final cid = await SessionManager.getCustomerId();
      debugPrint('[CHECKOUT_CUSTOMER_ID] id=$cid');
      if (cid == null) {
        debugPrint('[CHECKOUT_INIT] No customer ID, redirecting to login');
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      if (!mounted) return;

      // ── Ensure CartProvider is initialized for this customer ───────
      final cartProvider = context.read<CartProvider>();
      debugPrint(
        '[CHECKOUT_CART_INIT] CartProvider.customerId=${cartProvider.customerId}',
      );
      if (cartProvider.customerId != cid) {
        debugPrint(
          '[CHECKOUT_CART_INIT] Initializing CartProvider for customer $cid',
        );
        await cartProvider.initializeForCustomer(cid);
      }

      if (!mounted) return;

      // ── Guard: empty cart ──────────────────────────────────────────
      if (cartProvider.items.isEmpty) {
        debugPrint('[CHECKOUT_INIT] Cart is empty, going back');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your cart is empty. Add items before checkout.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        if (mounted) Navigator.pop(context);
        return;
      }

      // ── Guard: unavailable items ───────────────────────────────────
      if (cartProvider.hasUnavailableItem) {
        debugPrint('[CHECKOUT_INIT] Cart has unavailable items, going back');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Some items are unavailable. Please review your cart.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        if (mounted) Navigator.pop(context);
        return;
      }

      // ── Initialize CheckoutProvider ─────────────────────────────────
      debugPrint('[CHECKOUT_INIT] Calling CheckoutProvider.initialize($cid)');
      await context.read<CheckoutProvider>().initialize(cid);
      debugPrint('[CHECKOUT_INIT_DONE]');
    } catch (error, stackTrace) {
      debugPrint('[CHECKOUT_INIT_ERROR] $error');
      debugPrint('[CHECKOUT_INIT_STACK] $stackTrace');
      if (mounted) {
        final cp = context.read<CheckoutProvider>();
        // Force loading off if it got stuck
        // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
        cp.reset();
      }
    }
  }

  void _onRetry() {
    debugPrint('[CHECKOUT_RETRY]');
    _initialized = false;
    _initializeCheckout();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/cart');
    }
  }

  void _onChangeAddress() {
    Navigator.pushNamed(context, '/address-management');
  }

  void _onSelectVoucher() {
    Navigator.pushNamed(context, '/voucher-selection');
  }

  Future<void> _onPlaceOrder() async {
    final cp = context.read<CheckoutProvider>();
    debugPrint('[BANK_CHECKOUT_START] paymentMethod=${cp.paymentMethod}');

    debugPrint('[BANK_ORDER_CREATE_START]');
    final orderId = await cp.placeOrder();
    debugPrint('[BANK_ORDER_CREATE_DONE] orderId=$orderId');

    if (!mounted) return;
    if (orderId != null) {
      // Reload cart provider
      context.read<CartProvider>().loadCart();

      if (cp.paymentMethod == 'cash') {
        debugPrint(
          '[BANK_NAVIGATE_SUCCESS] Navigating to /order-success (cash)',
        );
        Navigator.pushReplacementNamed(
          context,
          '/order-success',
          arguments: orderId,
        );
      } else {
        debugPrint('[BANK_NAVIGATE_PAYMENT] orderId=$orderId');
        Navigator.pushReplacementNamed(context, '/payment', arguments: orderId);
      }
    } else if (cp.errorMessage != null) {
      debugPrint('[BANK_ORDER_ERROR] ${cp.errorMessage}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cp.errorMessage!),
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

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<CheckoutProvider>();

    if (cp.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // ── Error state ──────────────────────────────────────────────────
    if (cp.errorMessage != null && cp.cartItems.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: GestureDetector(
            onTap: _onBack,
            child: Container(
              margin: const EdgeInsets.all(8),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back,
                color: AppColors.text,
                size: 22,
              ),
            ),
          ),
          title: Text('Checkout', style: AppTextStyles.sectionTitle),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.destructive.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    color: AppColors.destructive,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Failed to Load Checkout',
                  style: AppTextStyles.sectionTitle.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  cp.errorMessage!,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 200,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _onRetry,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ── No address warning (but cart loaded OK) ──────────────────────
    // Handled inline in _buildAddressCard

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildItemsCard(cp),
                    const SizedBox(height: 16),
                    _buildAddressCard(cp),
                    const SizedBox(height: 16),
                    _buildDeliveryCard(),
                    const SizedBox(height: 16),
                    _buildVoucherCard(cp),
                    const SizedBox(height: 16),
                    _buildPaymentCard(cp),
                    const SizedBox(height: 16),
                    _buildSummaryCard(cp),
                  ],
                ),
              ),
            ),
            _buildPlaceButton(cp),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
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
        const SizedBox(width: 16),
        Text(
          'Checkout',
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildItemsCard(CheckoutProvider cp) {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Summary',
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          ...cp.cartItems.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ProductImage(
                      imagePath: d.productImagePath,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      d.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '×${d.cartItem.quantity}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${(d.lineTotal ~/ 1000)}k',
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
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

  Widget _buildAddressCard(CheckoutProvider cp) {
    final addr = cp.selectedAddress;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Delivery Info',
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: _onChangeAddress,
                child: Text(
                  'Change',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (addr == null) ...[
            const SizedBox(height: 14),
            Text(
              'No address selected. Add one in your profile.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.destructive,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _onChangeAddress,
              child: const Text('Add Address'),
            ),
          ] else ...[
            const SizedBox(height: 14),
            _row(Icons.person_outline, addr.recipientName),
            const SizedBox(height: 10),
            _row(Icons.phone_outlined, addr.phone),
            const SizedBox(height: 10),
            _row(Icons.location_on_outlined, addr.addressLine),
            if (addr.deliveryNote != null) ...[
              const SizedBox(height: 10),
              _row(Icons.note_outlined, addr.deliveryNote!),
            ],
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textMuted, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
      ],
    );
  }

  Widget _buildDeliveryCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery Option',
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: 14),
              Text(
                'Standard',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Free',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard(CheckoutProvider cp) {
    return GestureDetector(
      onTap: _onSelectVoucher,
      child: Container(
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
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.local_offer,
                color: AppColors.success,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Voucher',
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    cp.selectedPromotion != null
                        ? cp.selectedPromotion!.code
                        : 'Select a voucher',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: cp.selectedPromotion != null
                          ? AppColors.success
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (cp.selectedPromotion != null)
              GestureDetector(
                onTap: () {
                  cp.removePromotion();
                },
                child: const Icon(
                  Icons.close,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.input,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Select',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(CheckoutProvider cp) {
    final methods = [
      {'name': 'Cash', 'icon': Icons.money_outlined, 'id': 'cash'},
      {
        'name': 'Bank Transfer',
        'icon': Icons.account_balance_outlined,
        'id': 'bank_transfer',
      },
      {'name': 'Card', 'icon': Icons.credit_card_outlined, 'id': 'card'},
      {
        'name': 'E-wallet',
        'icon': Icons.account_balance_wallet_outlined,
        'id': 'e_wallet',
      },
    ];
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Method',
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          ...methods.map((m) {
            final sel = cp.paymentMethod == m['id'];
            return GestureDetector(
              onTap: () => cp.selectPaymentMethod(m['id'] as String),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.input,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: sel ? AppColors.primary : Colors.transparent,
                    width: sel ? 2 : 0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      m['icon'] as IconData,
                      color: sel ? AppColors.primary : AppColors.textMuted,
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        m['name'] as String,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: sel ? AppColors.primary : AppColors.textMuted,
                          width: 2,
                        ),
                      ),
                      child: sel
                          ? Container(
                              margin: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(CheckoutProvider cp) {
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
          _priceRow('Subtotal', '${(cp.subtotal ~/ 1000)}k'),
          if (cp.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _priceRow(
              'Discount',
              '-${(cp.discountAmount ~/ 1000)}k',
              color: AppColors.success,
            ),
          ],
          const SizedBox(height: 8),
          _priceRow('Delivery Fee', '${(cp.deliveryFeeAmount ~/ 1000)}k'),
          const SizedBox(height: 12),
          const Divider(color: AppColors.muted, height: 1),
          const SizedBox(height: 12),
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
                '${(cp.totalAmount ~/ 1000)}k',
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
    );
  }

  Widget _priceRow(String label, String value, {Color? color}) {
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
            color: color ?? AppColors.text,
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceButton(CheckoutProvider cp) {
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
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 58,
          child: ElevatedButton(
            onPressed: cp.isSubmitting || !cp.canPlaceOrder
                ? null
                : _onPlaceOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: AppColors.muted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: cp.isSubmitting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.white,
                      ),
                    ),
                  )
                : Text(
                    'Place Order · ${(cp.totalAmount ~/ 1000)}k',
                    style: AppTextStyles.button.copyWith(
                      fontSize: 16,
                      color: AppColors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
