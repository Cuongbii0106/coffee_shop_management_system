import 'package:flutter/material.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0), // Nền kem nhạt đặc trưng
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
              "Reports",
              style: TextStyle(
                color: Color(0xFF2D1500),
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            SizedBox(height: 4),
            Text(
              "Consolidated · December 2024",
              style: TextStyle(color: Color(0xFFA89280), fontSize: 13),
            ),
          ],
        ),
        actions: [
          // Nút tròn chứa icon tài liệu bên phải AppBar
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Color(0xFFF5EFE6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.description_outlined,
                color: Color(0xFF5C3A21),
                size: 22,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        children: [
          // 1. Lưới 4 thẻ chỉ số KPI trên cùng
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              _buildKPICard(
                "\$28,450",
                "Revenue",
                "↑ 14%",
                const Color(0xFF2EC4B6),
              ),
              _buildKPICard("1,247", "Orders", "↑ 9%", const Color(0xFF4EA8DE)),
              _buildKPICard(
                "134",
                "New Users",
                "↑ 22%",
                const Color(0xFF2EC4B6),
              ),
              _buildKPICard(
                "4.7 ★",
                "Avg Rating",
                "→ stable",
                const Color(0xFFA89280),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Khối biểu đồ xu hướng doanh thu (Revenue Trend)
          _buildChartContainer(
            title: "Revenue Trend",
            child: SizedBox(
              height: 140,
              child: CustomPaint(
                painter: RevenueLinePainter(),
                child: const Padding(
                  padding: EdgeInsets.only(top: 115),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Tue",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        "Wed",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        "Thu",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        "Fri",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        "Sat",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        "Sun",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3. Khối biểu đồ cột tăng trưởng người dùng (User Growth)
          _buildChartContainer(
            title: "User Growth",
            child: Column(
              children: [
                const SizedBox(height: 10),
                SizedBox(
                  height: 100,
                  child: CustomPaint(
                    painter: GridLinePainter(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildBar(30),
                        _buildBar(45),
                        _buildBar(55),
                        _buildBar(60),
                        _buildBar(70),
                        _buildBar(85),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Đẩy lệch nhẹ để khớp chân cột
                    SizedBox(width: 8),
                    Text(
                      "Aug",
                      style: TextStyle(color: Color(0xFFA89280), fontSize: 11),
                    ),
                    Text(
                      "Sep",
                      style: TextStyle(color: Color(0xFFA89280), fontSize: 11),
                    ),
                    Text(
                      "Oct",
                      style: TextStyle(color: Color(0xFFA89280), fontSize: 11),
                    ),
                    Text(
                      "Nov",
                      style: TextStyle(color: Color(0xFFA89280), fontSize: 11),
                    ),
                    Text(
                      "Dec",
                      style: TextStyle(color: Color(0xFFA89280), fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Khối hiệu năng danh mục sản phẩm (Category Performance)
          _buildChartContainer(
            title: "Category Performance",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Latte",
                      style: TextStyle(
                        color: Color(0xFF2D1500),
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          "\$9,673",
                          style: TextStyle(
                            color: Color(0xFF2D1500),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          "34%",
                          style: TextStyle(
                            color: Color(0xFFA89280),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Thanh Progress tỷ lệ phần trăm
                Container(
                  height: 8,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5EFE6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.34, // Đạt 34% độ dài thanh
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF5C3A21), // Màu nâu đậm đặc trưng
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // Widget tạo thẻ KPI nhỏ gọn
  Widget _buildKPICard(
    String value,
    String title,
    String trend,
    Color trendColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF2D1500),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFA89280),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trend,
            style: TextStyle(
              color: trendColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Khung bọc màu trắng bo góc lớn cho các cấu trúc biểu đồ bên trong
  Widget _buildChartContainer({required String title, required Widget child}) {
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
              color: Color(0xFF2D1500),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // Tạo thanh cột bo góc cho biểu đồ User Growth
  Widget _buildBar(double heightPercentage) {
    return Container(
      height: heightPercentage,
      width: 24,
      decoration: const BoxDecoration(
        color: Color(0xFFD4A373), // Màu vàng đất nhạt chuẩn ảnh vẽ
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(6),
        ),
      ),
    );
  }
}

// Lớp tự vẽ đường Line cong và vạch lưới cho Revenue Trend
class RevenueLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFEFEBE4)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Vẽ 3 đường lưới đứt đoạn (hoặc mờ) ngang
    for (int i = 1; i <= 3; i++) {
      double y = (size.height - 25) / 3 * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Vẽ đường cong đồ thị mượt mà màu nâu đậm
    final path = Path();
    path.moveTo(0, size.height * 0.52);
    path.cubicTo(
      size.width * 0.25,
      size.height * 0.58,
      size.width * 0.40,
      size.height * 0.35,
      size.width * 0.75,
      size.height * 0.30,
    );
    path.lineTo(size.width, size.height * 0.48);

    final linePaint = Paint()
      ..color = const Color(0xFF5C3A21)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Lớp tự vẽ lưới nền ngang mờ phía sau các cột
class GridLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFEFEBE4)
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      double y = size.height / 3 * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
