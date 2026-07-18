import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/notification_model.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cid = await SessionManager.getCustomerId();
      if (cid == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      if (mounted) context.read<NotificationProvider>().initForCustomer(cid);
    });
  }

  void _onTap(NotificationModel n) {
    context.read<NotificationProvider>().markAsRead(n.id!);
    if (n.orderId != null) {
      Navigator.pushNamed(context, '/order-tracking', arguments: n.orderId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotificationProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Notifications', style: AppTextStyles.sectionTitle),
        actions: [
          if (np.unreadCount > 0)
            TextButton(
              onPressed: () => np.markAllAsRead(),
              child: const Text('Mark All Read'),
            ),
        ],
      ),
      body: np.isLoading
          ? const Center(child: CircularProgressIndicator())
          : np.notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none,
                    size: 64,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications yet',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => np.loadAll(),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: np.notifications.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final n = np.notifications[i];
                  return GestureDetector(
                    onTap: () => _onTap(n),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: n.isRead ? AppColors.card : AppColors.input,
                        borderRadius: BorderRadius.circular(16),
                        border: n.isRead
                            ? null
                            : Border.all(
                                color: AppColors.primary.withValues(alpha: 0.2),
                              ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: n.type == 'order_status'
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : AppColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              n.type == 'order_status'
                                  ? Icons.receipt
                                  : Icons.notifications,
                              color: n.type == 'order_status'
                                  ? AppColors.primary
                                  : AppColors.accent,
                              size: 22,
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
                                        n.title,
                                        style: AppTextStyles.labelMedium
                                            .copyWith(
                                              fontWeight: n.isRead
                                                  ? FontWeight.w500
                                                  : FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    if (n.orderId != null)
                                      Text(
                                        '#${n.orderId}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  n.message,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textMuted,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatTime(n.createdAt),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')} ${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
