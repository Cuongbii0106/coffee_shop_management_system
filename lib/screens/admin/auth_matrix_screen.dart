import 'package:flutter/material.dart';

class AuthMatrixScreen extends StatefulWidget {
  const AuthMatrixScreen({super.key});

  @override
  State<AuthMatrixScreen> createState() => _AuthMatrixScreenState();
}

class _AuthMatrixScreenState extends State<AuthMatrixScreen> {
  String selectedRole = "Customer";

  // State quản lý trạng thái bật/tắt của các switch dựa theo hình ảnh
  final Map<String, bool> _permissions = {
    "View Menu": true,
    "Manage Products": false,
    "Manage Categories": false,
    "Place Order": true,
    "View All Orders": false,
    "Update Order": false,
    "Cancel Order": true,
    "View Users": false,
    "Lock Accounts": false,
    "Manage Roles": false,
    "Revenue Report": false,
    "Audit Logs": false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0), // Màu nền kem nhạt của app
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        elevation: 0,
        toolbarHeight: 70,
        leadingWidth: Navigator.canPop(context) ? 70 : null,
        leading: Navigator.canPop(context)
            ? Padding(
                padding: const EdgeInsets.only(left: 16.0, top: 8.0, bottom: 8.0),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF5EFE6),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFF2D1500),
                      size: 18,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              )
            : null,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Auth Matrix",
              style: TextStyle(
                color: Color(0xFF2D1500),
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            SizedBox(height: 4),
            Text(
              "Role permission management",
              style: TextStyle(
                color: Color(0xFFA89280),
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(
              right: 16.0,
              top: 12.0,
              bottom: 12.0,
            ),
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Permissions saved successfully!'),
                    backgroundColor: Color(0xFF5C3A21),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(
                  0xFF5C3A21,
                ), // Nền nút Save màu nâu đậm
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              child: const Text(
                "Save",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Bộ lọc vai trò (Role Chips)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: ["Customer", "Staff", "Manager", "Admin"].map((role) {
                bool isSel = selectedRole == role;
                return ChoiceChip(
                  label: Text(role),
                  selected: isSel,
                  labelStyle: TextStyle(
                    color: isSel ? Colors.white : const Color(0xFF5C3A21),
                    fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                  selectedColor: const Color(0xFF5C3A21),
                  backgroundColor: const Color(0xFFF5EFE6),
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      selectedRole = role;
                    });
                  },
                );
              }).toList(),
            ),
          ),

          // Danh sách các nhóm quyền hạn dạng cuộn
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _buildPermissionGroup("MENU", [
                  "View Menu",
                  "Manage Products",
                  "Manage Categories",
                ]),
                const SizedBox(height: 16),
                _buildPermissionGroup("ORDERS", [
                  "Place Order",
                  "View All Orders",
                  "Update Order",
                  "Cancel Order",
                ]),
                const SizedBox(height: 16),
                _buildPermissionGroup("USERS", [
                  "View Users",
                  "Lock Accounts",
                  "Manage Roles",
                ]),
                const SizedBox(height: 16),
                _buildPermissionGroup("REPORTS", [
                  "Revenue Report",
                  "Audit Logs",
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget dùng để nhóm các quyền vào một Container bo góc kín màu trắng
  Widget _buildPermissionGroup(String title, List<String> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tiêu đề của Group (MENU, ORDERS, USERS,...)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFFA89280), // Đã sửa lỗi màu ở đây
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Danh sách các switch item bên trong kèm vạch chia kẻ mờ
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (context, index) => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Divider(color: Color(0xFFF5EFE6), height: 1),
            ),
            itemBuilder: (context, index) {
              String itemName = items[index];
              return SwitchListTile(
                title: Text(
                  itemName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF2D1500),
                    fontSize: 15,
                  ),
                ),
                value: _permissions[itemName] ?? false,
                activeThumbColor: Colors.white,
                activeTrackColor: const Color(0xFF5C3A21),
                inactiveTrackColor: const Color(0xFFEFEBE4),
                inactiveThumbColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                onChanged: (bool value) {
                  setState(() {
                    _permissions[itemName] = value;
                  });
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
