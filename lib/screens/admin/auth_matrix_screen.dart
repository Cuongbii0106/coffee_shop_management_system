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
    final perms = FixedRolePermissions.forRole(_selectedRole.toLowerCase());
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Authorization Matrix', style: AppTextStyles.sectionTitle),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ['Customer', 'Staff', 'Manager', 'Admin']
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Permissions are fixed by application policy and cannot be modified here.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ...perms.map(
                  (p) => ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 22,
                    ),
                    title: Text(p, style: AppTextStyles.labelMedium),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
