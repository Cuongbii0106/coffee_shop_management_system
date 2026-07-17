import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/customer/customer_product_detail_screen.dart';
import 'screens/customer/customer_cart_screen.dart';
import 'screens/customer/customer_checkout_screen.dart';
import 'screens/customer/customer_address_screen.dart';
import 'screens/customer/customer_order_success_screen.dart';
import 'screens/customer/order_history_screen.dart';
import 'screens/admin/admin_navigation_holder.dart';

class BrewMateApp extends StatelessWidget {
  const BrewMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BrewMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // initialRoute: '/login',
      initialRoute: '/address',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const CustomerHomeScreen(),
        '/cart': (context) => const CartScreen(),
        '/product-detail': (context) => const ProductDetailScreen(),
        '/checkout': (context) => const CheckoutScreen(),
        '/address': (context) => const AddressScreen(),
        '/payment': (context) => const CheckoutScreen(),
        '/order-success': (context) => const OrderSuccessScreen(),
        '/my-orders': (context) => const OrderHistoryScreen(),
        '/order-history': (context) => const OrderHistoryScreen(),
        '/admin': (context) => const AdminNavigationHolder(),
      },
    );
  }
}
