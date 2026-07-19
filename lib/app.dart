import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';
import 'providers/order_provider.dart';
import 'providers/review_provider.dart';
import 'providers/staff_order_provider.dart';
import 'providers/staff_menu_provider.dart';
import 'providers/staff_promotion_provider.dart';
import 'providers/staff_report_provider.dart';
import 'providers/staff_feedback_provider.dart';
import 'providers/admin_customer_provider.dart';
import 'providers/admin_settings_provider.dart';
import 'providers/admin_staff_provider.dart';
import 'providers/admin_campaign_provider.dart';
import 'providers/admin_dashboard_provider.dart';
import 'providers/admin_report_provider.dart';
import 'providers/admin_audit_provider.dart';
import 'screens/admin/auth_matrix_screen.dart';
import 'screens/admin/campaign_engine_screen.dart';
import 'screens/admin/create_campaign_screen.dart';
import 'screens/admin/reports_screen.dart';
import 'screens/admin/audit_logs_screen.dart';
import 'screens/staff/staff_discounts_screen.dart';
import 'screens/staff/staff_create_discount_screen.dart';
import 'screens/staff/staff_reports_screen.dart';
import 'screens/staff/staff_feedback_screen.dart';
import 'screens/staff/staff_menu_screen.dart';
import 'screens/staff/staff_categories_screen.dart';
import 'screens/staff/staff_add_product_screen.dart';
import 'screens/staff/staff_edit_product_screen.dart';
import 'providers/notification_provider.dart';
import 'screens/customer/notifications_screen.dart';
import 'screens/staff/staff_orders_screen.dart';
import 'screens/staff/staff_order_detail_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/product_detail_screen.dart';
import 'screens/customer/product_search_screen.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/customer/checkout_screen.dart';
import 'screens/customer/customer_menu_screen.dart';
import 'screens/customer/payment_screen.dart';
import 'screens/customer/voucher_selection_screen.dart';
import 'screens/customer/order_success_screen.dart';
import 'screens/customer/order_history_screen.dart';
import 'screens/customer/order_tracking_screen.dart';
import 'screens/customer/write_review_screen.dart';
import 'screens/customer/profile_screen.dart';
import 'screens/customer/address_management_screen.dart';
import 'screens/customer/change_password_screen.dart';
import 'screens/customer/forgot_password_screen.dart';
import 'screens/customer/enter_otp_screen.dart';
import 'screens/customer/reset_password_screen.dart';
import 'screens/admin/admin_navigation_holder.dart';
import 'screens/admin/admin_users_screen.dart';
import 'screens/staff/staff_navigation_holder.dart';

class BrewMateApp extends StatelessWidget {
  const BrewMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CheckoutProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ReviewProvider()),
        ChangeNotifierProvider(create: (_) => StaffOrderProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => StaffMenuProvider()),
        ChangeNotifierProvider(create: (_) => StaffPromotionProvider()),
        ChangeNotifierProvider(create: (_) => StaffReportProvider()),
        ChangeNotifierProvider(create: (_) => StaffFeedbackProvider()),
        ChangeNotifierProvider(create: (_) => AdminCustomerProvider()),
        ChangeNotifierProvider(create: (_) => AdminSettingsProvider()),
        ChangeNotifierProvider(create: (_) => AdminStaffProvider()),
        ChangeNotifierProvider(create: (_) => AdminCampaignProvider()),
        ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
        ChangeNotifierProvider(create: (_) => AdminReportProvider()),
        ChangeNotifierProvider(create: (_) => AdminAuditProvider()),
      ],
      child: MaterialApp(
        title: 'BrewMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
          '/enter-otp': (context) => const EnterOtpScreen(),
          '/reset-password': (context) => const ResetPasswordScreen(),
          '/home': (context) => const CustomerHomeScreen(),
          '/product-detail': (context) => const ProductDetailScreen(),
          '/menu': (context) => const CustomerMenuScreen(),
          '/product-search': (context) => const ProductSearchScreen(),
          '/cart': (context) => const CartScreen(),
          '/checkout': (context) => const CheckoutScreen(),
          '/payment': (context) => const PaymentScreen(),
          '/voucher-selection': (context) => const VoucherSelectionScreen(),
          '/order-success': (context) => const OrderSuccessScreen(),
          '/order-history': (context) => const OrderHistoryScreen(),
          '/order-tracking': (context) => const OrderTrackingScreen(),
          '/write-review': (context) => const WriteReviewScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/address-management': (context) => const AddressManagementScreen(),
          '/change-password': (context) => const ChangePasswordScreen(),
          '/admin': (context) => const AdminNavigationHolder(),
          '/admin/auth-matrix': (context) => const AuthMatrixScreen(),
          '/admin/campaigns': (context) => const CampaignEngineScreen(),
          '/admin/campaign/create': (context) => const CreateCampaignScreen(),
          '/admin/campaign/edit': (context) => const CreateCampaignScreen(),
          '/admin/reports': (context) => const ReportsScreen(),
          '/admin/audit-logs': (context) => const AuditLogsScreen(),
          '/admin/staff-registry': (context) => Scaffold(
            appBar: AppBar(title: const Text('Staff Registry')),
            body: const AdminUsersScreen(
              initialSection: AdminUsersSection.staff,
            ),
          ),
          '/staff': (context) => const StaffNavigationHolder(),
          '/staff/orders': (context) => const StaffOrdersScreen(),
          '/staff/order-detail': (context) => const StaffOrderDetailScreen(),
          '/staff/menu': (context) => const StaffMenuScreen(),
          '/staff/categories': (context) => const StaffCategoriesScreen(),
          '/staff/product/add': (context) => const StaffAddProductScreen(),
          '/staff/product/edit': (context) => const StaffEditProductScreen(),
          '/staff/discounts': (context) => const StaffDiscountsScreen(),
          '/staff/discount/create': (context) =>
              const StaffCreateDiscountScreen(),
          '/staff/discount/edit': (context) =>
              const StaffCreateDiscountScreen(),
          '/staff/reports': (context) => const StaffReportsScreen(),
          '/staff/feedback': (context) => const StaffFeedbackScreen(),
          '/notifications': (context) => const NotificationsScreen(),
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isLoading && authProvider.currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (authProvider.isLoggedIn) {
      if (authProvider.isAdmin) {
        return const AdminNavigationHolder();
      } else if (authProvider.isStaff) {
        return const StaffNavigationHolder();
      } else {
        return const CustomerHomeScreen();
      }
    }

    return const LoginScreen();
  }
}
