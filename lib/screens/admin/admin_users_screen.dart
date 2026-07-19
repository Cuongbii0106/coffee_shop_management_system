import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'lock_account_screen.dart';
import 'staff_registry_screen.dart';

/// Section within the Admin Users tab.
enum AdminUsersSection { customers, staff }

/// Combined Users screen with Customer and Staff sections.
///
/// Replaces the standalone LockAccountScreen as the "Users" tab content
/// in [AdminNavigationHolder]. The Staff section embeds the real
/// [StaffRegistryScreen] which was previously unreachable from the UI.
class AdminUsersScreen extends StatefulWidget {
  final AdminUsersSection initialSection;

  const AdminUsersScreen({
    super.key,
    this.initialSection = AdminUsersSection.customers,
  });

  @override
  State<AdminUsersScreen> createState() => AdminUsersScreenState();
}

// ignore: public_state_class, so AdminNavigationHolder can call switchTo()
// ignore: public_state_class
class AdminUsersScreenState extends State<AdminUsersScreen> {
  late AdminUsersSection _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  /// Switch to a specific section. Called externally (e.g. from Dashboard).
  void switchTo(AdminUsersSection section) {
    if (_section == section) return;
    setState(() => _section = section);
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = _section == AdminUsersSection.staff;

    if (isStaff) {
      debugPrint('[ADMIN_USERS_SECTION] section=staff');
    }

    return Column(
      children: [
        // ── Section selector ───────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AdminUsersSection>(
              segments: const [
                ButtonSegment<AdminUsersSection>(
                  value: AdminUsersSection.customers,
                  label: Text('Customers'),
                  icon: Icon(Icons.people_outline, size: 18),
                ),
                ButtonSegment<AdminUsersSection>(
                  value: AdminUsersSection.staff,
                  label: Text('Staff'),
                  icon: Icon(Icons.badge_outlined, size: 18),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (selection) {
                setState(() => _section = selection.first);
              },
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.primary;
                  }
                  return AppColors.input;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.white;
                  }
                  return AppColors.text;
                }),
              ),
            ),
          ),
        ),

        const SizedBox(height: 4),

        // ── Content ────────────────────────────────────────────────────
        Expanded(
          child: IndexedStack(
            index: _section == AdminUsersSection.customers ? 0 : 1,
            children: const [
              // Customers section — full Scaffold from LockAccountScreen
              LockAccountScreen(),
              // Staff section — full Scaffold from StaffRegistryScreen
              StaffRegistryScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
