import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/staff_order_provider.dart';

class StaffOrderDetailScreen extends StatefulWidget {
  const StaffOrderDetailScreen({super.key});

  @override
  State<StaffOrderDetailScreen> createState() => _StaffOrderDetailScreenState();
}

class _StaffOrderDetailScreenState extends State<StaffOrderDetailScreen> {
  int? _orderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final oid = args is int ? args : null;
      if (oid != null) {
        _orderId = oid;
        context.read<StaffOrderProvider>().loadOrderDetail(oid);
      }
    });
  }

  Future<void> _onUpdateStatus() async {
    if (_orderId == null) return;
    final p = context.read<StaffOrderProvider>();
    final order = p.selectedOrder;
    if (order == null) return;

    String actionLabel;
    final status = order['order_status'] as String;
    switch (status) {
      case 'pending_confirmation':
        actionLabel = 'Confirm Order';
        break;
      case 'confirmed':
        actionLabel = 'Start Preparing';
        break;
      case 'preparing':
        actionLabel = 'Mark Ready';
        break;
      case 'ready':
        actionLabel = 'Start Delivery';
        break;
      case 'delivering':
        actionLabel = 'Complete Order';
        break;
      default:
        return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(actionLabel),
        content: Text('Are you sure you want to $actionLabel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final ok = await p.updateStatus(_orderId!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? '$actionLabel successful.'
                : (p.error ??
                      'Action failed. The order may have already changed.'),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppColors.success : AppColors.destructive,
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
    final p = context.watch<StaffOrderProvider>();
    final o = p.selectedOrder;

    if (p.isLoading && o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (p.error != null && o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Order Detail')),
        body: Center(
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
                p.error!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.destructive,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => p.loadOrderDetail(_orderId!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Order Detail')),
        body: const Center(child: Text('Order not found.')),
      );
    }

    final status = o['order_status'] as String;
    final canAct = [
      'pending_confirmation',
      'confirmed',
      'preparing',
      'ready',
      'delivering',
    ].contains(status);
    final isBlocked = status == 'completed' || status == 'cancelled';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          o['order_code'] as String,
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => p.loadOrderDetail(_orderId!),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _row('Name', o['customer_name'] as String? ?? ''),
                    _row('Phone', o['customer_phone'] as String? ?? ''),
                    _row('Address', o['delivery_address'] as String? ?? ''),
                    _row('Status', _label(status)),
                    _row(
                      'Payment',
                      '${o['payment_method']} · ${_label(o['payment_status'] as String? ?? '')}',
                    ),
                    if (o['employee_name'] != null)
                      _row('Processed By', o['employee_name'] as String),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Items',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...p.selectedItems.map(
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
                    const Divider(),
                    _sumRow(
                      'Subtotal',
                      '${(o['subtotal'] as int? ?? 0) ~/ 1000}k',
                    ),
                    if ((o['discount_amount'] as int? ?? 0) > 0)
                      _sumRow(
                        'Discount',
                        '-${(o['discount_amount'] as int) ~/ 1000}k',
                        color: AppColors.success,
                      ),
                    _sumRow(
                      'Delivery',
                      '${(o['delivery_fee'] as int? ?? 0) ~/ 1000}k',
                    ),
                    _sumRow(
                      'Total',
                      '${(o['total_amount'] as int? ?? 0) ~/ 1000}k',
                      valueStyle: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (o['voucher_code'] != null)
                      _sumRow(
                        'Voucher',
                        o['voucher_code'] as String,
                        color: AppColors.success,
                      ),
                  ],
                ),
              ),
              if (p.selectedHistory.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status History',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...p.selectedHistory.map(
                        (h) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${h['from_status'] ?? '—'} → ${h['to_status']} · ${(h['created_at'] as String).substring(0, 16)}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: canAct && !isBlocked
          ? Container(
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
                  height: 52,
                  child: ElevatedButton(
                    onPressed: p.isUpdating ? null : _onUpdateStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor: AppColors.primary.withValues(
                        alpha: 0.6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: p.isUpdating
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
                        : Text(
                            _actionLabel(status),
                            style: AppTextStyles.button.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  String _label(String s) => s
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  String _actionLabel(String status) {
    switch (status) {
      case 'pending_confirmation':
        return 'Confirm Order';
      case 'confirmed':
        return 'Start Preparing';
      case 'preparing':
        return 'Mark Ready';
      case 'ready':
        return 'Start Delivery';
      case 'delivering':
        return 'Complete Order';
      default:
        return '';
    }
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMedium,
          ),
        ),
      ],
    ),
  );

  Widget _sumRow(
    String label,
    String value, {
    TextStyle? valueStyle,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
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
              AppTextStyles.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: color ?? AppColors.text,
              ),
        ),
      ],
    ),
  );
}
