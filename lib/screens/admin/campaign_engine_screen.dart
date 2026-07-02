import 'package:flutter/material.dart';
import 'create_campaign_screen.dart';

class CampaignEngineScreen extends StatelessWidget {
  const CampaignEngineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0), // Màu nền kem nhạt đồng bộ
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
              "Campaign Engine",
              style: TextStyle(
                color: Color(0xFF2D1500),
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            SizedBox(height: 4),
            Text(
              "Marketing campaigns",
              style: TextStyle(color: Color(0xFFA89280), fontSize: 13),
            ),
          ],
        ),
      ),
      // Dùng Nút Thêm Mới dạng FloatingActionButton bo tròn màu nâu đặc trưng
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateCampaignScreen()),
          );
        },
        backgroundColor: const Color(0xFF5C3A21),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        children: [
          // Row chứa 3 thẻ thống kê trên cùng (KPI Cards)
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  "2",
                  "Active",
                  const Color(0xFF2EC4B6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  "1",
                  "Scheduled",
                  const Color(0xFF4EA8DE),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  "1,342",
                  "Total Reach",
                  const Color(0xFF2D1500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Danh sách các thẻ Campaign Cards
          _buildCampaignCard(
            icon: Icons.email_outlined,
            title: "Weekend Special",
            subtitle: "Email · Dec 14–16",
            status: "Active",
            statusColor: const Color(0xFFE8F8F5),
            statusTextColor: const Color(0xFF2EC4B6),
            reach: "450",
            openRate: "23%",
          ),
          const SizedBox(height: 16),
          _buildCampaignCard(
            icon: Icons.notifications_none_rounded,
            title: "New Product Launch",
            subtitle: "Push · Dec 10–12",
            status: "Active",
            statusColor: const Color(0xFFE8F8F5),
            statusTextColor: const Color(0xFF2EC4B6),
            reach: "892",
            openRate: "41%",
          ),
          const SizedBox(height: 16),
          _buildCampaignCard(
            icon: Icons.chat_bubble_outline_rounded,
            title: "Morning Coffee Promo",
            subtitle: "SMS · Dec 20",
            status: "Scheduled",
            statusColor: const Color(0xFFEDF2FA),
            statusTextColor: const Color(0xFF4EA8DE),
            reach: null, // Thẻ này không có chỉ số Reach/Open Rate trong ảnh
            openRate: null,
            extraFooter: const Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: Color(0xFF4EA8DE),
                ),
                SizedBox(width: 6),
                Text(
                  "Launches Dec 20",
                  style: TextStyle(
                    color: Color(0xFF4EA8DE),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildCampaignCard(
            icon: Icons.email_outlined,
            title: "Loyalty Reward",
            subtitle: "Email · Nov 28–30",
            status: "Ended",
            statusColor: const Color(0xFFF0ECE6),
            statusTextColor: const Color(0xFFA89280),
            reach: "320",
            openRate: "35%",
          ),
          const SizedBox(
            height: 32,
          ), // Khoảng trống cuối danh sách để tránh đè nút bấm
        ],
      ),
    );
  }

  // Component xây dựng các khối đếm số lượng trên cùng
  Widget _buildSummaryCard(String value, String label, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: valueColor == const Color(0xFF2D1500)
                  ? const Color(0xFF2D1500)
                  : valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: valueColor == const Color(0xFF2D1500)
                  ? const Color(0xFFA89280)
                  : valueColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Component xây dựng thẻ chi tiết chiến dịch (Campaign Card)
  Widget _buildCampaignCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String status,
    required Color statusColor,
    required Color statusTextColor,
    String? reach,
    String? openRate,
    Widget? extraFooter,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon tròn background màu nude nhạt
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5EFE6),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF5C3A21), size: 24),
              ),
              const SizedBox(width: 14),
              // Tiêu đề và nhãn phụ
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF2D1500),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFFA89280),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // Nhãn trạng thái (Active, Scheduled, Ended)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          // Phần chỉ số Reach & Open Rate (nếu có dữ liệu)
          if (reach != null && openRate != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const SizedBox(
                  width: 62,
                ), // Đẩy khoảng cách thẳng hàng với chữ tiêu đề
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "REACH",
                      style: TextStyle(
                        color: Color(0xFFA89280),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reach,
                      style: const TextStyle(
                        color: Color(0xFF2D1500),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "OPEN RATE",
                      style: TextStyle(
                        color: Color(0xFFA89280),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      openRate,
                      style: const TextStyle(
                        color: Color(0xFF2D1500),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],

          // Phần footer đặc biệt (Ví dụ như nhãn thời gian của "Morning Coffee Promo")
          if (extraFooter != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 62.0),
              child: extraFooter,
            ),
          ],
        ],
      ),
    );
  }
}
