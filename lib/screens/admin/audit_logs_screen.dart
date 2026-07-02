import 'package:flutter/material.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  String selectedFilter = "All";

  final List<Map<String, dynamic>> _logs = [
    {
      "type": "red",
      "action": "Locked account",
      "target": "@tom_keller",
      "role": "ADMIN",
      "author": "Admin (You)",
      "time": "09:41 AM",
    },
    {
      "type": "yellow",
      "action": "Updated Auth Matrix",
      "target": "Staff permissions",
      "role": "ADMIN",
      "author": "Admin (You)",
      "time": "09:30 AM",
    },
    {
      "type": "red",
      "action": "Deleted product",
      "target": "Old Dark Blend",
      "role": "STAFF",
      "author": "Alex C.",
      "time": "09:15 AM",
    },
    {
      "type": "blue",
      "action": "Created campaign",
      "target": "Weekend Special",
      "role": "ADMIN",
      "author": "Admin (You)",
      "time": "08:55 AM",
    },
    {
      "type": "yellow",
      "action": "Updated product",
      "target": "Hazelnut Cappuccino",
      "role": "STAFF",
      "author": "James K.",
      "time": "08:40 AM",
    },
    {
      "type": "yellow",
      "action": "Changed system settings",
      "target": "Enabled maintenance",
      "role": "ADMIN",
      "author": "Admin (You)",
      "time": "08:30 AM",
    },
    {
      "type": "green",
      "action": "Created discount code",
      "target": "BREW2FREE",
      "role": "ADMIN",
      "author": "Admin (You)",
      "time": "08:10 AM",
    },
    {
      "type": "green",
      "action": "Completed order",
      "target": "#BM-0830",
      "role": "STAFF",
      "author": "Maria S.",
      "time": "07:55 AM",
    },
  ];

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> filteredLogs = _logs.where((log) {
      if (selectedFilter == "All") return true;
      return log["role"].toString().toLowerCase() ==
          selectedFilter.toLowerCase();
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        elevation: 0,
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
          "Audit Logs",
          style: TextStyle(
            color: Color(0xFF2D1500),
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              children: ["All", "Admin", "Staff"].map((filter) {
                bool isSel = selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSel,
                    labelStyle: TextStyle(
                      color: isSel ? Colors.white : const Color(0xFF5C3A21),
                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    ),
                    selectedColor: const Color(0xFF5C3A21),
                    backgroundColor: const Color(0xFFF5EFE6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    showCheckmark: false,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          selectedFilter = filter; // Đã chạy mượt mà không lỗi
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              "TODAY · DECEMBER 14, 2024",
              style: TextStyle(
                color: Color(0xFFA89280),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredLogs.length,
              itemBuilder: (context, index) {
                return _buildLogCard(filteredLogs[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    Color baseColor;
    IconData iconData = Icons.timeline_rounded; // Đã sửa icon lỗi tại đây

    switch (log["type"]) {
      case "red":
        baseColor = const Color(0xFFFFEBEA);
        break;
      case "blue":
        baseColor = const Color(0xFFEDF2FA);
        break;
      case "green":
        baseColor = const Color(0xFFE8F8F5);
        break;
      default:
        baseColor = const Color(0xFFFFF9E6);
    }

    Color iconColor = log["type"] == "red"
        ? const Color(0xFFE63946)
        : log["type"] == "blue"
        ? const Color(0xFF4EA8DE)
        : log["type"] == "green"
        ? const Color(0xFF2EC4B6)
        : const Color(0xFFD4A373);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: baseColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconData, color: iconColor, size: 20),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 1.5,
                  height: 24,
                  color: const Color(0xFFEFEBE4),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        log["action"],
                        style: const TextStyle(
                          color: Color(0xFF2D1500),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        log["time"],
                        style: const TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    log["target"],
                    style: const TextStyle(
                      color: Color(0xFFA89280),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5EFE6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          log["role"],
                          style: const TextStyle(
                            color: Color(0xFFA89280),
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "by ${log["author"]}",
                        style: const TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
