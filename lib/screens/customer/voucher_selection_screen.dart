import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/promotion_model.dart';
import '../../data/repositories/promotion_repository.dart';
import '../../providers/checkout_provider.dart';

class VoucherSelectionScreen extends StatefulWidget {
  const VoucherSelectionScreen({super.key});

  @override
  State<VoucherSelectionScreen> createState() => _VoucherSelectionScreenState();
}

class _VoucherSelectionScreenState extends State<VoucherSelectionScreen>
    with SingleTickerProviderStateMixin {
  final PromotionRepository _promoRepo = PromotionRepository();
  final TextEditingController _promoController = TextEditingController();
  late TabController _tabController;
  bool _isApplying = false;
  String? _selectedPromoId;
  String? _promoError;
  List<PromotionModel> _allPromos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Preselect from CheckoutProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final promo = context.read<CheckoutProvider>().selectedPromotion;
      if (promo != null) _selectedPromoId = promo.id.toString();
      _loadPromos();
    });
  }

  @override
  void dispose() {
    _promoController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPromos() async {
    setState(() => _isLoading = true);
    try {
      _allPromos = await _promoRepo.getAvailablePromotions();
    } catch (_) {
      _allPromos = [];
    }
    if (mounted) setState(() => _isLoading = false);
  }

  List<PromotionModel> get _available =>
      _allPromos.where((p) => p.isUsable).toList();

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  void _onSelect(String id) {
    setState(() {
      _selectedPromoId = id;
      _promoError = null;
    });
  }

  Future<void> _onApplyCode() async {
    final code = _promoController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _isApplying = true;
      _promoError = null;
    });
    try {
      final promo = await _promoRepo.findByCode(code);
      if (!mounted) return;
      if (promo != null && promo.isUsable) {
        setState(() => _selectedPromoId = promo.id.toString());
        _promoController.clear();
      } else {
        setState(
          () => _promoError = 'Invalid, expired, or fully used promo code.',
        );
      }
    } catch (_) {
      _promoError = 'Invalid code.';
    }
    if (mounted) setState(() => _isApplying = false);
  }

  void _onApplyVoucher() {
    if (_selectedPromoId != null) {
      final promo = _allPromos.firstWhere(
        (p) => p.id.toString() == _selectedPromoId,
      );
      context.read<CheckoutProvider>().selectPromotion(promo);
    } else {
      context.read<CheckoutProvider>().removePromotion();
    }
    Navigator.pop(context);
  }

  Widget _buildCard(PromotionModel promo, {bool disabled = false}) {
    final sel = promo.id.toString() == _selectedPromoId;
    return GestureDetector(
      onTap: disabled ? null : () => _onSelect(promo.id.toString()),
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: sel ? AppColors.primary : AppColors.muted,
            width: sel ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: promo.discountType == DiscountType.fixed
                    ? Text(
                        '${(promo.discountValue ~/ 1000)}k',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      )
                    : Text(
                        '${promo.discountValue}%',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promo.code,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    promo.title,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Min. ${(promo.minOrderValue ~/ 1000)}k · Exp. ${promo.endAt.substring(0, 10)}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  if (promo.maxDiscount != null)
                    Text(
                      'Max discount ${(promo.maxDiscount! ~/ 1000)}k',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            if (!disabled)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: sel ? AppColors.primary : AppColors.muted,
                    width: 2,
                  ),
                ),
                child: sel
                    ? const Icon(
                        Icons.check,
                        color: AppColors.primary,
                        size: 16,
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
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
                        Icons.close,
                        color: AppColors.text,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Vouchers',
                      style: AppTextStyles.sectionTitle.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.input,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        controller: _promoController,
                        style: AppTextStyles.input,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Enter promo code',
                          hintStyle: AppTextStyles.inputHint,
                          prefixIcon: const Icon(
                            Icons.local_offer_outlined,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isApplying ? null : _onApplyCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isApplying
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ),
            if (_promoError != null)
              Padding(
                padding: const EdgeInsets.only(left: 24, top: 8),
                child: Text(
                  _promoError!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.destructive,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _available.isEmpty
                  ? Center(
                      child: Text(
                        'No vouchers available.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      itemCount: _available.length,
                      itemBuilder: (_, i) => _buildCard(_available[i]),
                    ),
            ),
            _buildApplyButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyButton() {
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
          height: 56,
          child: ElevatedButton(
            onPressed: _onApplyVoucher,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(
              'Apply Voucher',
              style: AppTextStyles.button.copyWith(color: AppColors.white),
            ),
          ),
        ),
      ),
    );
  }
}
