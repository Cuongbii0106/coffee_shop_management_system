import 'package:flutter/material.dart';
import 'lock_account_screen.dart';
import 'auth_matrix_screen.dart';
import 'staff_registry_screen.dart';
import 'campaign_engine_screen.dart';
import 'audit_logs_screen.dart';
import 'reports_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0), // Nền kem nhạt theo UI thiết kế
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. HEADER AREA ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Admin Panel · Thu, Dec 14',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D1A12),
                        ),
                      ),
                    ],
                  ),
                  const CircleAvatar(
                    radius: 24,
                    backgroundImage: NetworkImage(
                      'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=100&auto=format&fit=crop&q=60',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // --- 2. REVENUE CARD (Khối doanh thu chính) ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF8B5E3C,
                  ), // Màu nâu đặc trưng của quán coffee
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B5E3C).withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "TODAY'S REVENUE",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Icon(
                          Icons.local_cafe_rounded,
                          color: Colors.white.withOpacity(0.2),
                          size: 32,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '\$1,240.50',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        fontFamily:
                            'Serif', // Tạo nét đặc trưng cho con số doanh thu
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.arrow_upward,
                          color: Colors.greenAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '18% compared to yesterday',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _buildSubRevenueItem('This Month', '\$28,450'),
                        const SizedBox(width: 32),
                        _buildSubRevenueItem('This Year', '\$312.8K'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- 3. QUICK STATS ROW (Hàng 3 chỉ số nhỏ) ---
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      '47',
                      'Orders',
                      '+5 today',
                      Icons.assignment_outlined,
                      const Color(0xFFE89A5E),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReportsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      '634',
                      'Users',
                      '+12 today',
                      Icons.people_outline,
                      const Color(0xFF629470),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LockAccountScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      '8',
                      'Staff',
                      'All active',
                      Icons.person_outline,
                      const Color(0xFF6B80B6),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const StaffRegistryScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // --- 4. WEEKLY SALES CHART SECTION (Khu vực biểu đồ) ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Weekly Sales',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D1A12),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E9DC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'This Week',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8B5E3C),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Giả lập cột biểu đồ chuẩn thiết kế tỉ lệ
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildBarChartColumn('Mon', 0.4),
                        _buildBarChartColumn('Tue', 0.6),
                        _buildBarChartColumn('Wed', 0.5),
                        _buildBarChartColumn('Thu', 0.7),
                        _buildBarChartColumn('Fri', 0.8),
                        _buildBarChartColumn('Sat', 1.0), // Cột cao nhất
                        _buildBarChartColumn('Sun', 0.75),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- 5. SYSTEM SHORTCUTS GRID (4 nút chuyển hướng nhanh) ---
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap:
                    true, // Quan trọng: chống tràn màn hình khi lồng trong ScrollView
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  _buildShortcutButton(
                    Icons.assignment_ind_outlined,
                    'Staff Registry',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StaffRegistryScreen(),
                        ),
                      );
                    },
                  ),
                  _buildShortcutButton(
                    Icons.shield_outlined,
                    'Auth Matrix',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AuthMatrixScreen(),
                        ),
                      );
                    },
                  ),
                  _buildShortcutButton(
                    Icons.electric_bolt_outlined,
                    'Campaigns',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CampaignEngineScreen(),
                        ),
                      );
                    },
                  ),
                  _buildShortcutButton(
                    Icons.analytics_outlined,
                    'Audit Logs',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AuditLogsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // --- 6. BEST SELLING PRODUCTS (Top sản phẩm bán chạy) ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Best Selling Products',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D1A12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildProductRow(
                      '1',
                      'Classic Latte',
                      '142 orders',
                      '\$639',
                      'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=100',
                    ),
                    const Divider(height: 20, color: Color(0xFFF3E9DC)),
                    _buildProductRow(
                      '2',
                      'Hazelnut Cappuccino',
                      '118 orders',
                      '\$614',
                      'https://images.unsplash.com/photo-1534778101976-62847782c213?w=100',
                    ),
                    const Divider(height: 20, color: Color(0xFFF3E9DC)),
                    _buildProductRow(
                      '3',
                      'Vanilla Cold Brew',
                      '97 orders',
                      '\$563',
                      'https://images.unsplash.com/photo-1517701604599-bb29b565090c?w=100',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Widget phụ hỗ trợ đóng gói code sạch sẽ hơn ---

  Widget _buildSubRevenueItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    String trend,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFF3E9DC).withOpacity(0.5),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D1A12),
                ),
              ),
              Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                trend,
                style: TextStyle(
                  color: trend.contains('+') ? Colors.green : Colors.grey[600],
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBarChartColumn(String day, double heightFactor) {
    return Column(
      children: [
        Container(
          height: 100, // Chiều cao tối đa cố định cho chart
          width: 24,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: const Color(0xFFF3E9DC).withOpacity(0.5),
            borderRadius: BorderRadius.circular(6),
          ),
          child: FractionallySizedBox(
            heightFactor: heightFactor,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF5C3D2E), // Cột màu nâu đậm sẫm
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(day, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
      ],
    );
  }

  Widget _buildShortcutButton(
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF3E9DC).withOpacity(0.5),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFFAF6F0),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF8B5E3C), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D1A12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductRow(
    String rank,
    String name,
    String sales,
    String price,
    String imageUrl,
  ) {
    return Row(
      children: [
        Text(
          rank,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            imageUrl,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, color: Colors.grey),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D1A12),
                  fontSize: 14,
                ),
              ),
              Text(
                sales,
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
            ],
          ),
        ),
        Text(
          price,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D1A12),
          ),
        ),
      ],
    );
  }
}
