import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_dashboard_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  final VoidCallback? onNavigateToUsersStaff;

  const AdminDashboardScreen({super.key, this.onNavigateToUsersStaff});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AdminDashboardProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminDashboardProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Admin Dashboard', style: AppTextStyles.sectionTitle),
      ),
      body: p.isLoading
          ? const Center(child: CircularProgressIndicator())
          : p.error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    p.error!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.destructive,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => p.load(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => p.load(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview',
                      style: AppTextStyles.sectionTitle.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _card(
                          'Customers',
                          '${p.activeCustomers}',
                          Icons.people,
                          AppColors.primary,
                          '${p.totalCustomers} total · ${p.lockedCustomers} locked',
                        ),
                        const SizedBox(width: 12),
                        _card(
                          'Staff',
                          '${p.activeStaff}',
                          Icons.badge,
                          Colors.green,
                          '${p.lockedEmployees} locked',
                          onTap: widget.onNavigateToUsersStaff,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _card(
                          'Orders Today',
                          '${p.ordersToday}',
                          Icons.receipt,
                          Colors.blue,
                          '${p.pendingOrders} pending',
                        ),
                        const SizedBox(width: 12),
                        _card(
                          'Revenue Today',
                          '${(p.revenueToday ~/ 1000)}k',
                          Icons.monetization_on,
                          Colors.orange,
                          '${p.completedToday} completed',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _card(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_ios, size: 10, color: color),
              ],
            ],
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Expanded(
        child: Semantics(
          label: 'Open Staff Registry',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: card,
          ),
        ),
      );
    }

    return Expanded(child: card);
  }
}
