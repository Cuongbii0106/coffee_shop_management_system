import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/order_detail_model.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../providers/order_provider.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  int? _orderId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cid = await SessionManager.getCustomerId();
      if (cid == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      final args = ModalRoute.of(context)?.settings.arguments;
      final oid = args is int ? args : null;
      if (oid == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }
      _orderId = oid;
      await context.read<OrderProvider>().initializeForCustomer(cid);
      await context.read<OrderProvider>().loadOrderDetail(oid);
      if (mounted) setState(() => _isLoading = false);
    });
  }

  void _onBack() {
    if (Navigator.canPop(context))
      Navigator.pop(context);
    else
      Navigator.pushReplacementNamed(context, '/order-history');
  }

  void _onCancel() {
    final op = context.read<OrderProvider>();
    showDialog(
      context: context,
      builder: (ctx) {
        String? reason;
        return StatefulBuilder(
          builder: (ctx, setD) => Dialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.destructive,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cancel Order?',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You can only cancel before staff confirms your order.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...[
                    'Change of mind',
                    'Ordered by mistake',
                    'Found a better option',
                    'Other',
                  ].map(
                    (r) => GestureDetector(
                      onTap: () => setD(() => reason = r),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.input,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: reason == r
                                ? AppColors.primary
                                : Colors.transparent,
                            width: reason == r ? 2 : 0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: reason == r
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                  width: 2,
                                ),
                              ),
                              child: reason == r
                                  ? Container(
                                      margin: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              r,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: reason == r
                                    ? AppColors.primary
                                    : AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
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
                          child: const Text('Keep Order'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: op.isCancelling
                              ? null
                              : () async {
                                  Navigator.pop(ctx);
                                  final ok = await op.cancelOrder(
                                    _orderId!,
                                    reason,
                                  );
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Order cancelled successfully.'
                                              : 'This order can no longer be cancelled.',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: ok
                                            ? AppColors.success
                                            : AppColors.destructive,
                                        margin: const EdgeInsets.all(16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.destructive,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: op.isCancelling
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
                              : const Text('Cancel Order'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _onContactStore() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Contacting store...'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();
    if (_isLoading || op.isLoadingDetail) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final detail = op.selectedOrder;
    if (detail == null) {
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
                  'Order not found.',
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

    final order = detail.order;
    final isCancelled = order.orderStatus == OrderStatus.cancelled;

    // Timeline
    final steps = [
      _TimelineStep(
        'Order Placed',
        order.createdAt,
        isCancelled ? false : true,
        Icons.receipt,
      ),
      _TimelineStep(
        'Confirmed',
        order.confirmedAt,
        !isCancelled && order.confirmedAt != null,
        Icons.check_circle_outline,
      ),
      _TimelineStep(
        'Preparing',
        order.preparingAt,
        !isCancelled && order.preparingAt != null,
        Icons.coffee,
      ),
      _TimelineStep(
        'Ready',
        order.readyAt,
        !isCancelled && order.readyAt != null,
        Icons.task_alt,
      ),
      _TimelineStep(
        'Delivering',
        order.deliveringAt,
        !isCancelled && order.deliveringAt != null,
        Icons.local_shipping,
      ),
      _TimelineStep(
        'Completed',
        order.completedAt,
        !isCancelled && order.completedAt != null,
        Icons.celebration,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => op.refreshSelectedOrder(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(),
                      const SizedBox(height: 24),
                      _statusBanner(order, isCancelled),
                      const SizedBox(height: 24),
                      _timeline(steps, isCancelled),
                      const SizedBox(height: 24),
                      _detailCards(detail),
                    ],
                  ),
                ),
              ),
            ),
            _bottomActions(detail),
          ],
        ),
      ),
    );
  }

  Widget _header() {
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
        Expanded(
          child: Text(
            'Order Tracking',
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusBanner(OrderModel order, bool isCancelled) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B4F3A), Color(0xFF5C3D2E)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            order.orderCode,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isCancelled
                  ? 'Cancelled'
                  : order.orderStatus.replaceAll('_', ' '),
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isCancelled
                ? 'Order has been cancelled'
                : 'Estimated: ${order.estimatedAt?.substring(0, 16) ?? 'N/A'}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(List<_TimelineStep> steps, bool isCancelled) {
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
        children: steps.asMap().entries.map((e) {
          final i = e.key;
          final s = e.value;
          final last = i == steps.length - 1;
          final active = s.isActive;
          return SizedBox(
            height: last ? 64 : 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 32,
                  child: Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? AppColors.primary : AppColors.input,
                        ),
                        child: Icon(
                          isCancelled && i > 1
                              ? Icons.close
                              : active
                              ? Icons.check
                              : s.icon,
                          size: 16,
                          color: active ? AppColors.white : AppColors.textMuted,
                        ),
                      ),
                      if (!last)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: active ? AppColors.primary : AppColors.input,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.label,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: active ? AppColors.text : AppColors.textMuted,
                        ),
                      ),
                      if (s.timestamp != null)
                        Text(
                          s.timestamp!.substring(0, 16),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _detailCards(OrderDetailModel detail) {
    final order = detail.order;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(bottom: 14),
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
                'Order Items',
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...detail.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.orderItem.productName,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${item.orderItem.sizeName} · ${item.orderItem.sugarLevel} · ${item.orderItem.iceLevel}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (item.toppings.isNotEmpty)
                              Text(
                                item.toppings
                                    .map((t) => t.toppingName)
                                    .join(', '),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '×${item.orderItem.quantity}',
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(item.lineTotal ~/ 1000)}k',
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(color: AppColors.muted),
              const SizedBox(height: 8),
              _sumRow('Subtotal', '${(order.subtotal ~/ 1000)}k'),
              if (order.discountAmount > 0) ...[
                const SizedBox(height: 4),
                _sumRow(
                  'Discount',
                  '-${(order.discountAmount ~/ 1000)}k',
                  color: AppColors.success,
                ),
              ],
              const SizedBox(height: 4),
              _sumRow('Delivery', '${(order.deliveryFee ~/ 1000)}k'),
              const SizedBox(height: 8),
              const Divider(color: AppColors.muted),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${(order.totalAmount ~/ 1000)}k',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (order.voucherCode != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Voucher: ${order.voucherCode}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(bottom: 14),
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
                'Delivery',
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _sumRow('Recipient', order.recipientName),
              const SizedBox(height: 4),
              _sumRow('Phone', order.recipientPhone),
              const SizedBox(height: 4),
              _sumRow('Address', order.deliveryAddress),
            ],
          ),
        ),
        Container(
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
                'Payment',
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _sumRow('Method', order.paymentMethod),
              const SizedBox(height: 4),
              _sumRow('Status', order.paymentStatus),
              if (detail.payment?.transactionCode != null) ...[
                const SizedBox(height: 4),
                _sumRow('Txn', detail.payment!.transactionCode!),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sumRow(String label, String value, {Color? color}) {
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

  Widget _buildReviewAction(OrderDetailModel detail) {
    return FutureBuilder<Set<int>>(
      future: FeedbackRepository().getReviewedProductIds(
        detail.order.customerId,
        detail.order.id!,
      ),
      builder: (ctx, snap) {
        final unreviewed = detail.items
            .where(
              (i) => !(snap.data?.contains(i.orderItem.productId) ?? false),
            )
            .toList();
        if (unreviewed.isEmpty) {
          return SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: null,
              icon: const Icon(
                Icons.check_circle,
                size: 20,
                color: AppColors.success,
              ),
              label: const Text(
                'All Reviewed',
                style: TextStyle(color: AppColors.success),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.success),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          );
        }
        return SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () {
              if (unreviewed.length == 1) {
                Navigator.pushNamed(
                  context,
                  '/write-review',
                  arguments: {
                    'orderId': detail.order.id,
                    'productId': unreviewed.first.orderItem.productId,
                  },
                ).then((_) => setState(() {}));
              } else {
                _showReviewPicker(detail, unreviewed);
              }
            },
            icon: const Icon(Icons.star, size: 20),
            label: Text('Write Review (${unreviewed.length} remaining)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showReviewPicker(OrderDetailModel detail, List<dynamic> unreviewed) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Select Product to Review',
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...unreviewed.map(
              (item) => ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    item.orderItem.productImagePath ?? '',
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.coffee, color: AppColors.primary),
                  ),
                ),
                title: Text(
                  item.orderItem.productName,
                  style: AppTextStyles.labelMedium,
                ),
                subtitle: Text(
                  '${item.orderItem.sizeName} · ${item.orderItem.sugarLevel}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(
                    context,
                    '/write-review',
                    arguments: {
                      'orderId': detail.order.id,
                      'productId': item.orderItem.productId,
                    },
                  ).then((_) => setState(() {}));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomActions(OrderDetailModel detail) {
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (detail.canCancel)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: context.watch<OrderProvider>().isCancelling
                      ? null
                      : _onCancel,
                  icon: const Icon(Icons.close, size: 20),
                  label: const Text('Cancel Order'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.destructive,
                    side: const BorderSide(color: AppColors.destructive),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            if (detail.canCancel) const SizedBox(height: 12),
            if (detail.canReview)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildReviewAction(detail),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _onContactStore,
                icon: const Icon(Icons.headset_mic_outlined, size: 20),
                label: const Text('Contact Store'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep {
  final String label;
  final String? timestamp;
  final bool isActive;
  final IconData icon;
  const _TimelineStep(this.label, this.timestamp, this.isActive, this.icon);
}
