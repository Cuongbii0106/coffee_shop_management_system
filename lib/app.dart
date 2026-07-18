import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';
import 'providers/order_provider.dart';
import 'providers/review_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/product_detail_screen.dart';
import 'screens/customer/product_search_screen.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/customer/checkout_screen.dart';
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
import 'screens/staff/staff_navigation_holder.dart';

class BrewMateApp extends StatelessWidget {
  const BrewMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => CartProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => CheckoutProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ReviewProvider(),
        ),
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
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (authProvider.isLoggedIn) {
      final user = authProvider.currentUser!;
      if (user.role == 'admin' || user.role == 'staff') {
        return const AdminNavigationHolder();
      } else {
        return const CustomerHomeScreen();
      }
    }

    return const LoginScreen();
  }
}
