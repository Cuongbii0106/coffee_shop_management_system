import 'package:flutter/material.dart';
import 'admin_dashboard_screen.dart';
import 'lock_account_screen.dart';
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

  final List<Widget> _screens = [
    const AdminDashboardScreen(),
    const LockAccountScreen(),
    const AuthMatrixScreen(),
    const ReportsScreen(),
    const SystemSettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF5C3A21),
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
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
