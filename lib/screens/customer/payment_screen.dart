import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/order_repository.dart';
import '../../domain/services/payment_service.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final OrderRepository _orderRepo = OrderRepository();
  final PaymentService _paymentService = PaymentService();

  OrderModel? _order;
  bool _isLoading = true;
  bool _isConfirming = false;
  String? _error;
  int? _orderId;
  int? _customerId;
  bool _initialized = false; // double-tap / re-init guard

  // Local demo bank info — single source
  static const _bankName = 'BrewMate Coffee';
  static const _bankAccount = '1234567890';
  static const _bankBank = 'Vietcombank';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPayment());
  }

  Future<void> _initPayment() async {
    if (_initialized) {
      debugPrint('[PAYMENT_INIT] Already initialized, skipping');
      return;
    }
    _initialized = true;

    try {
      debugPrint('[PAYMENT_SCREEN_OPENED]');

      // ── Verify customer ──────────────────────────────────────────
      final cid = await SessionManager.getCustomerId();
      debugPrint('[PAYMENT_CUSTOMER_ID] id=$cid');
      if (cid == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      _customerId = cid;

      if (!mounted) return;

      // ── Parse orderId from route arguments ──────────────────────
      final args = ModalRoute.of(context)?.settings.arguments;
      final oid = args is int ? args : null;
      debugPrint('[PAYMENT_ORDER_ID] orderId=$oid');
      if (oid == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _error = 'Order not found.';
          });
        }
        return;
      }
      _orderId = oid;

      // ── Load order ──────────────────────────────────────────────
      await _loadOrder();
    } catch (error, stackTrace) {
      debugPrint('[PAYMENT_ERROR] $error');
      debugPrint('[PAYMENT_STACK] $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _loadOrder() async {
    debugPrint('[PAYMENT_LOAD_START]');
    _isLoading = true;
    if (mounted) setState(() {});

    try {
      debugPrint(
        '[PAYMENT_ORDER_LOAD_START] orderId=$_orderId customerId=$_customerId',
      );
      final order = await _orderRepo
          .getById(_orderId!, _customerId!)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException(
              '[PAYMENT_LOAD_TIMEOUT] Loading order timed out',
            ),
          );
      debugPrint('[PAYMENT_ORDER_LOAD_DONE] found=${order != null}');

      if (!mounted) return;
      if (order == null) {
        setState(() {
          _isLoading = false;
          _error = 'Order not found.';
        });
        return;
      }
      setState(() {
        _order = order;
        _isLoading = false;
        _error = null;
      });
      debugPrint('[PAYMENT_LOAD_DONE] paymentStatus=${order.paymentStatus}');
    } catch (error, stackTrace) {
      debugPrint('[PAYMENT_ERROR] $error');
      debugPrint('[PAYMENT_STACK] $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load payment info.';
        });
      }
    }
  }

  void _onRetry() {
    debugPrint('[PAYMENT_RETRY]');
    _initialized = false;
    _initPayment();
  }

  void _onBack() {
    Navigator.pushReplacementNamed(
      context,
      '/order-success',
      arguments: _orderId,
    );
  }

  Future<void> _onConfirm() async {
    debugPrint('[PAYMENT_CONFIRM_BUTTON]');

    // ── Double-tap guard ──────────────────────────────────────────
    if (_isConfirming) {
      debugPrint('[PAYMENT_CONFIRM] Already confirming, ignoring double-tap');
      return;
    }

    // ── Guard: already paid ───────────────────────────────────────
    if (_order?.paymentStatus == 'paid') {
      debugPrint('[PAYMENT_CONFIRM] Already paid, navigating to success');
      if (mounted) {
        Navigator.pushReplacementNamed(
          context,
          '/order-success',
          arguments: _orderId,
        );
      }
      return;
    }

    setState(() {
      _isConfirming = true;
      _error = null;
    });

    try {
      final success = await _paymentService
          .confirmLocalPayment(_orderId!, _customerId!)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw TimeoutException(
              '[PAYMENT_CONFIRM_TIMEOUT] Payment confirmation timed out after 20s',
            ),
          );

      debugPrint('[PAYMENT_CONFIRM_DONE] success=$success');
      if (!mounted) return;

      if (success) {
        debugPrint('[PAYMENT_NAVIGATE_SUCCESS] orderId=$_orderId');
        Navigator.pushReplacementNamed(
          context,
          '/order-success',
          arguments: _orderId,
        );
      }
    } catch (error, stackTrace) {
      debugPrint('[PAYMENT_ERROR] $error');
      debugPrint('[PAYMENT_STACK] $stackTrace');
      if (mounted) {
        setState(() {
          _isConfirming = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $label'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    if (_error != null || _order == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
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
                      size: 40,
                      color: AppColors.destructive,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Payment Error',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _error ?? 'Something went wrong.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 140,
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
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 140,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.pushReplacementNamed(context, '/home'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.muted),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Go Home'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final order = _order!;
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
                    const SizedBox(height: 24),
                    _buildOrderCard(order),
                    const SizedBox(height: 20),
                    _buildBankInfo(order),
                    const SizedBox(height: 12),
                    _buildDemoNote(),
                  ],
                ),
              ),
            ),
            _buildConfirmButton(),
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
          'Payment',
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          _infoRow('Order Code', order.orderCode),
          const SizedBox(height: 8),
          _infoRow(
            'Total',
            '${(order.totalAmount ~/ 1000)}k',
            valueStyle: AppTextStyles.labelLarge.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _infoRow('Method', order.paymentMethod),
          const SizedBox(height: 8),
          _infoRow('Status', order.paymentStatus),
        ],
      ),
    );
  }

  Widget _buildBankInfo(OrderModel order) {
    final content = 'BREW ORDER ${order.orderCode}';
    return Container(
      padding: const EdgeInsets.all(20),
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
            'Bank Transfer Information',
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _copyRow('Account', _bankName, null),
          const SizedBox(height: 12),
          _copyRow(
            'Account No.',
            _bankAccount,
            () => _copy(_bankAccount, 'account number'),
          ),
          const SizedBox(height: 12),
          _copyRow('Bank', _bankBank, null),
          const SizedBox(height: 12),
          _copyRow(
            'Amount',
            '${(order.totalAmount ~/ 1000)}k',
            null,
            valueColor: AppColors.primary,
          ),
          const SizedBox(height: 12),
          _copyRow(
            'Content',
            content,
            () => _copy(content, 'transfer content'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {TextStyle? valueStyle}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
        Text(
          value,
          style:
              valueStyle ??
              AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _copyRow(
    String label,
    String value,
    VoidCallback? onCopy, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.text,
                ),
              ),
            ],
          ),
        ),
        if (onCopy != null)
          GestureDetector(
            onTap: onCopy,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.input,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.copy, color: AppColors.primary, size: 18),
            ),
          ),
      ],
    );
  }

  Widget _buildDemoNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.input,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.textMuted, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Demo payment – no real bank transaction. '
              'Tap "Confirm Payment" to simulate a successful transfer.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmButton() {
    final isPaid = _order?.paymentStatus == 'paid';
    if (isPaid) {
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
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushReplacementNamed(
                context,
                '/order-success',
                arguments: _orderId,
              ),
              icon: const Icon(Icons.check),
              label: const Text('View Order'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ),
      );
    }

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
            onPressed: _isConfirming ? null : _onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: _isConfirming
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
                    'Confirm Payment · ${(_order?.totalAmount ?? 0) ~/ 1000}k',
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
