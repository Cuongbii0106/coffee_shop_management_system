import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_customer_provider.dart';
import '../../providers/admin_settings_provider.dart';
import '../../providers/admin_staff_provider.dart';
import '../../providers/admin_campaign_provider.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../providers/admin_report_provider.dart';
import '../../providers/admin_audit_provider.dart';
import 'admin_dashboard_screen.dart';
import 'admin_users_screen.dart';
import 'auth_matrix_screen.dart';
import 'reports_screen.dart';
import 'system_settings_screen.dart';

class AdminNavigationHolder extends StatefulWidget {
  const AdminNavigationHolder({super.key});

  @override
  State<AdminNavigationHolder> createState() => _AdminNavigationHolderState();
}

class _AdminNavigationHolderState extends State<AdminNavigationHolder> {
  int _currentIndex = 0;

  /// Key to access AdminUsersScreen state for programmatic section switching.
  final _usersKey = GlobalKey<AdminUsersScreenState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      AdminDashboardScreen(onNavigateToUsersStaff: _navigateToUsersStaff),
      AdminUsersScreen(key: _usersKey),
      const AuthMatrixScreen(),
      const ReportsScreen(),
      const SystemSettingsScreen(),
    ];
  }

  /// Navigate to Users tab → Staff section.
  /// Called from the Dashboard Staff KPI card.
  void _navigateToUsersStaff() {
    debugPrint('[ADMIN_DASHBOARD_STAFF_TAP]');
    debugPrint('[ADMIN_NAVIGATE_USERS] section=staff');

    // Switch Users tab to Staff section
    _usersKey.currentState?.switchTo(AdminUsersSection.staff);

    // Switch to Users tab (index 1) if not already there
    if (_currentIndex != 1) {
      setState(() => _currentIndex = 1);
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              // Reset all providers
              context.read<AdminCustomerProvider>().reset();
              context.read<AdminSettingsProvider>().reset();
              context.read<AdminStaffProvider>().reset();
              context.read<AdminCampaignProvider>().reset();
              context.read<AdminDashboardProvider>().reset();
              context.read<AdminReportProvider>().reset();
              context.read<AdminAuditProvider>().reset();
              // Reset navigation state
              _currentIndex = 0;
              _usersKey.currentState?.switchTo(AdminUsersSection.customers);
              // Logout
              context.read<AuthProvider>().logout().then((_) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              });
            },
            child: const Text('Log Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Admin · ${auth.displayName}'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF5C3A21),
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline_rounded),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shield_outlined),
            label: 'Roles',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description_outlined),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
