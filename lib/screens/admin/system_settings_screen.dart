import 'package:flutter/material.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  // Quản lý trạng thái bật/tắt của các Switch theo đúng hình ảnh mẫu
  final Map<String, bool> _settingsState = {
    "Push Notifications": true,
    "Email Alerts": true,
    "SMS Notifications": false,
    "Card": true,
    "GoPay": true,
    "OVO": true,
    "DANA": true,
    "Cash": true,
    "Maintenance Mode": false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFFAF6F0,
      ), // Nền màu kem nhạt đồng bộ toàn hệ thống
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        elevation: 0,
        toolbarHeight: 60,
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
        title: const Text(
          "System Settings",
          style: TextStyle(
            color: Color(0xFF2D1500),
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // 1. NHÓM CẤU HÌNH CHUNG (GENERAL)
          _buildGroupContainer(
            title: "GENERAL",
            children: [
              _buildValueRow("App Name", "BrewMate", hasArrow: false),
              _buildDivider(),
              _buildValueRow("Currency", "USD (\$)", hasArrow: true),
              _buildDivider(),
              _buildValueRow("Timezone", "UTC-8 PST", hasArrow: true),
              _buildDivider(),
              _buildValueRow("Language", "English", hasArrow: true),
            ],
          ),
          const SizedBox(height: 16),

          // 2. NHÓM THÔNG BÁO (NOTIFICATIONS)
          _buildGroupContainer(
            title: "NOTIFICATIONS",
            children: [
              _buildSwitchRow("Push Notifications"),
              _buildDivider(),
              _buildSwitchRow("Email Alerts"),
              _buildDivider(),
              _buildSwitchRow("SMS Notifications"),
            ],
          ),
          const SizedBox(height: 16),

          // 3. NHÓM PHƯƠNG THỨC THANH TOÁN (PAYMENT METHODS)
          _buildGroupContainer(
            title: "PAYMENT METHODS",
            children: [
              _buildSwitchRow("Card"),
              _buildDivider(),
              _buildSwitchRow("GoPay"),
              _buildDivider(),
              _buildSwitchRow("OVO"),
              _buildDivider(),
              _buildSwitchRow("DANA"),
              _buildDivider(),
              _buildSwitchRow("Cash"),
            ],
          ),
          const SizedBox(height: 16),

          // 4. NHÓM BẢO TRÌ (MAINTENANCE)
          _buildGroupContainer(
            title: "MAINTENANCE",
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  "Maintenance Mode",
                  style: TextStyle(
                    color: Color(0xFF2D1500),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                subtitle: const Text(
                  "Disable customer access temporarily",
                  style: TextStyle(color: Color(0xFFA89280), fontSize: 13),
                ),
                value: _settingsState["Maintenance Mode"] ?? false,
                activeThumbColor: Colors.white,
                activeTrackColor: const Color(0xFF5C3A21),
                inactiveTrackColor: const Color(0xFFEFEBE4),
                inactiveThumbColor: Colors.white,
                onChanged: (bool value) {
                  setState(() {
                    _settingsState["Maintenance Mode"] = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              // Nút Clear Cache bo góc viền mảnh
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text(
                    "Clear Cache",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF5C3A21),
                    side: const BorderSide(
                      color: Color(0xFFEFEBE4),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 5. THÔNG TIN PHIÊN BẢN HỆ THỐNG Ở CUỐI CÙNG
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Text(
                  "BrewMate Management System",
                  style: TextStyle(color: Color(0xFFA89280), fontSize: 12),
                ),
                SizedBox(height: 4),
                Text(
                  "Version 2.1.0 (Build 241214)",
                  style: TextStyle(
                    color: Color(0xFF2D1500),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Khung chứa bọc nền trắng, bo góc 24 cho từng phân mục lớn
  Widget _buildGroupContainer({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFA89280),
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  // Dòng text hiển thị cấu hình có kèm giá trị text bên phải (Ví dụ: Currency -> USD)
  Widget _buildValueRow(String key, String value, {required bool hasArrow}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            key,
            style: const TextStyle(
              color: Color(0xFF2D1500),
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
          Row(
            children: [
              Text(
                value,
                style: const TextStyle(color: Color(0xFFA89280), fontSize: 15),
              ),
              if (hasArrow) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Color(0xFFA89280),
                  size: 14,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // Dòng chứa nhãn và Switch gạt bật tắt đồng bộ màu sắc
  Widget _buildSwitchRow(String title) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF2D1500),
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
      value: _settingsState[title] ?? false,
      activeThumbColor: Colors.white,
      activeTrackColor: const Color(0xFF5C3A21), // Nâu đậm khi bật
      inactiveTrackColor: const Color(0xFFEFEBE4), // Xám kem khi tắt
      inactiveThumbColor: Colors.white,
      onChanged: (bool value) {
        setState(() {
          _settingsState[title] = value;
        });
      },
    );
  }

  // Đường phân cách mỏng nhạt giữa các dòng
  Widget _buildDivider() {
    return const Divider(color: Color(0xFFFAF6F0), height: 1, thickness: 1);
  }
}
