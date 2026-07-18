import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class Voucher {
  final String id;
  final String code;
  final String description;
  final double discount;
  final double minSpend;
  final String expiryDate;
  final String status; // 'available', 'used', 'expired'

  const Voucher({
    required this.id,
    required this.code,
    required this.description,
    required this.discount,
    required this.minSpend,
    required this.expiryDate,
    required this.status,
  });
}

class VoucherSelectionScreen extends StatefulWidget {
  const VoucherSelectionScreen({super.key});

  @override
  State<VoucherSelectionScreen> createState() => _VoucherSelectionScreenState();
}

class _VoucherSelectionScreenState extends State<VoucherSelectionScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _promoController = TextEditingController();
  String? _selectedVoucherId;
  late TabController _tabController;
  bool _isApplying = false;

  final List<Voucher> _vouchers = const [
    Voucher(
      id: '1',
      code: 'BREW2FREE',
      description: '15% off your entire order',
      discount: 15,
      minSpend: 10.00,
      expiryDate: '2026-08-15',
      status: 'available',
    ),
    Voucher(
      id: '2',
      code: 'WELCOME10',
      description: '\$2.00 off first order',
      discount: 2.00,
      minSpend: 5.00,
      expiryDate: '2026-12-31',
      status: 'available',
    ),
    Voucher(
      id: '3',
      code: 'COFFEELOVER',
      description: '20% off any coffee drink',
      discount: 20,
      minSpend: 8.00,
      expiryDate: '2026-09-01',
      status: 'available',
    ),
    Voucher(
      id: '4',
      code: 'SUMMER50',
      description: '50% off cold brew drinks',
      discount: 50,
      minSpend: 15.00,
      expiryDate: '2026-07-20',
      status: 'available',
    ),
    Voucher(
      id: '5',
      code: 'FREESHIP',
      description: 'Free delivery on your order',
      discount: 1.50,
      minSpend: 0,
      expiryDate: '2026-06-30',
      status: 'used',
    ),
    Voucher(
      id: '6',
      code: 'NEWYEAR25',
      description: '25% off New Year special',
      discount: 25,
      minSpend: 20.00,
      expiryDate: '2026-01-05',
      status: 'expired',
    ),
  ];

  List<Voucher> get _filteredVouchers {
    final tabIndex = _tabController.index;
    final status = ['available', 'used', 'expired'][tabIndex];
    return _vouchers.where((v) => v.status == status).toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Pre-select the currently applied voucher
    _selectedVoucherId = '1'; // BREW2FREE
  }

  @override
  void dispose() {
    _promoController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, _selectedVoucherId);
    } else {
      Navigator.pushReplacementNamed(context, '/checkout');
    }
  }

  void _onApplyPromo() {
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() => _isApplying = true);

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() => _isApplying = false);

      final match = _vouchers.where(
          (v) => v.code.toUpperCase() == code && v.status == 'available');
      if (match.isNotEmpty) {
        setState(() => _selectedVoucherId = match.first.id);
        _promoController.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Invalid or expired promo code'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.destructive,
            margin: const EdgeInsets.all(16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    });
  }

  void _onSelectVoucher(String id) {
    setState(() => _selectedVoucherId = id);
  }

  void _onApplyVoucher() {
    Navigator.pop(context, _selectedVoucherId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildPromoInput(),
            const SizedBox(height: 16),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildVoucherList('available'),
                  _buildVoucherList('used'),
                  _buildVoucherList('expired'),
                ],
              ),
            ),
            _buildApplyButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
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
              child: const Icon(Icons.close,
                  color: AppColors.text, size: 22),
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
    );
  }

  Widget _buildPromoInput() {
    return Padding(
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
                      horizontal: 16, vertical: 16),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isApplying ? null : _onApplyPromo,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              child: _isApplying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.white),
                      ),
                    )
                  : Text(
                      'Apply',
                      style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.input,
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.white,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle:
            AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppTextStyles.labelSmall,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: 'Available'),
          Tab(text: 'Used'),
          Tab(text: 'Expired'),
        ],
      ),
    );
  }

  Widget _buildVoucherList(String status) {
    final vouchers = _vouchers.where((v) => v.status == status).toList();

    if (vouchers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer_outlined,
                size: 64, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              'No $status vouchers',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      itemCount: vouchers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _buildVoucherCard(vouchers[index]);
      },
    );
  }

  Widget _buildVoucherCard(Voucher voucher) {
    final isSelected = voucher.id == _selectedVoucherId;
    final isDisabled = voucher.status != 'available';

    return GestureDetector(
      onTap: isDisabled ? null : () => _onSelectVoucher(voucher.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : isDisabled
                    ? AppColors.muted
                    : Colors.transparent,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(
                  alpha: isSelected ? 0.1 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDisabled
                    ? AppColors.muted
                    : AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: voucher.discount < 10
                    ? Text(
                        '\$${voucher.discount.toStringAsFixed(2)}',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDisabled
                              ? AppColors.textMuted
                              : AppColors.success,
                          fontSize: 14,
                        ),
                      )
                    : Text(
                        '${voucher.discount.toInt()}%',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDisabled
                              ? AppColors.textMuted
                              : AppColors.success,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          voucher.code,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDisabled
                                ? AppColors.textMuted
                                : AppColors.text,
                          ),
                        ),
                      ),
                      if (isDisabled)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.muted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            voucher.status == 'used' ? 'Used' : 'Expired',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    voucher.description,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDisabled
                          ? AppColors.textMuted.withValues(alpha: 0.7)
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule,
                          size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        'Expires ${voucher.expiryDate}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (voucher.minSpend > 0) ...[
                        const Icon(Icons.shopping_cart_outlined,
                            size: 12, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          'Min. \$${voucher.minSpend.toStringAsFixed(2)}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (!isDisabled)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.muted,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check,
                        color: AppColors.primary, size: 16)
                    : null,
              ),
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
              foregroundColor: AppColors.white,
              elevation: 0,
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
