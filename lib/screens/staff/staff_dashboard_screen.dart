import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_order_provider.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final eid = auth.currentEmployee?.id;
      if (eid == null) {
        debugPrint('[STAFF_DASHBOARD_INIT_ERROR] employee=null');
        return;
      }
      debugPrint('[STAFF_DASHBOARD_INIT] employeeId=$eid');
      context.read<StaffOrderProvider>().initForEmployee(eid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffOrderProvider>();
    final auth = context.watch<AuthProvider>();

    if (p.isLoading && p.recentOrders.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final c = p.counts;
    final pending = (c['pending_confirmation'] ?? 0) + (c['confirmed'] ?? 0);
    final preparing = (c['preparing'] ?? 0) + (c['ready'] ?? 0);
    final delivering = c['delivering'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Staff Portal',
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => p.refreshAll(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => p.refreshAll(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good Morning, ${auth.displayName}!',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  _stat(
                    'Pending',
                    '$pending',
                    Icons.access_time,
                    Colors.orange,
                    onTap: () => _navigateOrders('pending_confirmation'),
                  ),
                  _stat(
                    'Preparing',
                    '$preparing',
                    Icons.coffee_outlined,
                    AppColors.primary,
                    onTap: () => _navigateOrders('preparing'),
                  ),
                  _stat(
                    'Delivering',
                    '$delivering',
                    Icons.local_shipping,
                    const Color(0xFF8B5CF6),
                    onTap: () => _navigateOrders('delivering'),
                  ),
                  _stat(
                    'Completed',
                    '${p.todayCompleted}',
                    Icons.check_circle,
                    Colors.green,
                    subtitle: 'Today · ${(p.todayRevenue ~/ 1000)}k',
                  ),
                ],
              ),
              const SizedBox(height: 32),
              if (p.recentOrders.isNotEmpty) ...[
                Text(
                  'Recent Orders',
                  style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 16),
                ...p.recentOrders.map((o) => _orderTile(o)),
              ],
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateOrders(String status) {
    Navigator.pushNamed(context, '/staff/orders', arguments: status);
  }

  Widget _stat(
    String label,
    String value,
    IconData icon,
    Color color, {
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.05),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.green,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _orderTile(Map<String, dynamic> o) {
    final sc = _statusColor(o['order_status'] as String? ?? '');
    final orderId = (o['id'] as num?)?.toInt();
    return GestureDetector(
      onTap: () {
        debugPrint('[STAFF_RECENT_TAP] keys=${o.keys}');
        debugPrint('[STAFF_RECENT_ORDER_ID] id=$orderId');
        if (orderId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid order data.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        Navigator.pushNamed(context, '/staff/order-detail', arguments: orderId);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.input,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.coffee, color: AppColors.textMuted),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o['order_code'] as String,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${o['customer_name']}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: sc.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _statusLabel(o['order_status'] as String? ?? ''),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: sc,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String s) {
    if (s.contains('confirm')) return Colors.orange;
    if (s == 'confirmed') return Colors.orange;
    if (s == 'preparing' || s == 'ready') return const Color(0xFF3B82F6);
    if (s == 'delivering') return const Color(0xFF8B5CF6);
    if (s == 'completed') return Colors.green;
    if (s == 'cancelled') return AppColors.destructive;
    return AppColors.textMuted;
  }

  String _statusLabel(String s) {
    return s
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
