import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/auth/fixed_role_permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';

class AuthMatrixScreen extends StatefulWidget {
  const AuthMatrixScreen({super.key});

  @override
  State<AuthMatrixScreen> createState() => _AuthMatrixScreenState();
}

class _AuthMatrixScreenState extends State<AuthMatrixScreen> {
  String _selectedRole = 'Customer';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.read<AuthProvider>().isAdmin) {
        Navigator.pushReplacementNamed(context, '/admin');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final allowed = FixedRolePermissions.forRole(_selectedRole.toLowerCase());
    final allPerms = FixedRolePermissions.allKnownPermissions;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Authorization Matrix', style: AppTextStyles.sectionTitle),
      ),
      body: Column(
        children: [
          // ── Role chips ──────────────────────────────────────────────
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ['Customer', 'Staff', 'Admin']
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(r),
                        selected: _selectedRole == r,
                        onSelected: (_) => setState(() => _selectedRole = r),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _selectedRole == r
                              ? AppColors.white
                              : AppColors.text,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          // ── Banner ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Permissions are predefined in this version. Dynamic role configuration is not yet available.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Permission list ─────────────────────────────────────────
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: allPerms.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final perm = allPerms[i];
                final isAllowed = allowed.contains(perm);
                return ListTile(
                  leading: Icon(
                    isAllowed ? Icons.check_circle : Icons.cancel,
                    color: isAllowed ? AppColors.success : Colors.grey,
                    size: 22,
                  ),
                  title: Text(
                    perm,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isAllowed ? AppColors.text : AppColors.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
