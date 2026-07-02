import 'package:flutter/material.dart';

class CreateCampaignScreen extends StatefulWidget {
  const CreateCampaignScreen({super.key});

  @override
  State<CreateCampaignScreen> createState() => _CreateCampaignScreenState();
}

class _CreateCampaignScreenState extends State<CreateCampaignScreen> {
  // Trạng thái lựa chọn cho Channel và Target Audience
  String selectedChannel = "Push";
  String selectedAudience = "All Users";
  bool scheduleForLater = false;

  // Controllers để lấy dữ liệu nhập vào
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0), // Nền kem nhạt chuẩn UI
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        elevation: 0,
        leadingWidth: 70,
        // Nút back dạng tròn màu trắng ngà
        leading: Padding(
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
        ),
        title: const Text(
          "Create Campaign",
          style: TextStyle(
            color: Color(0xFF2D1500),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Nội dung form dạng cuộn
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // Khối 1: CAMPAIGN DETAILS
                _buildFormSection(
                  children: [
                    _buildSectionHeader("CAMPAIGN DETAILS"),
                    const SizedBox(height: 12),
                    // Input Campaign Name
                    _buildInputField(
                      controller: _nameController,
                      hintText: "Campaign Name",
                      icon: Icons.electric_bolt_rounded,
                    ),
                    const SizedBox(height: 16),
                    // Lựa chọn Channel
                    const Text(
                      "Channel",
                      style: TextStyle(
                        color: Color(0xFF2D1500),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildChannelChip("Push", Icons.notifications_rounded),
                        const SizedBox(width: 8),
                        _buildChannelChip("Email", Icons.email_rounded),
                        const SizedBox(width: 8),
                        _buildChannelChip("SMS", Icons.chat_bubble_rounded),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Lựa chọn Target Audience
                    const Text(
                      "Target Audience",
                      style: TextStyle(
                        color: Color(0xFF2D1500),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildAudienceChip("All Users"),
                        const SizedBox(width: 8),
                        _buildAudienceChip("Loyal Members"),
                        const SizedBox(width: 8),
                        _buildAudienceChip("New Users"),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Khối 2: MESSAGE CONTENT
                _buildFormSection(
                  children: [
                    _buildSectionHeader("MESSAGE CONTENT"),
                    const SizedBox(height: 12),
                    // Input Message Title
                    _buildInputField(
                      controller: _titleController,
                      hintText: "Message Title",
                      icon: Icons.description_outlined,
                    ),
                    const SizedBox(height: 12),
                    // Input Message Body (Nhiều dòng)
                    _buildInputField(
                      controller: _messageController,
                      hintText: "Write your message here...",
                      icon: Icons.chat_bubble_outline_rounded,
                      maxLines: 4,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Khối 3: SCHEDULE
                _buildFormSection(
                  children: [
                    _buildSectionHeader("SCHEDULE"),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "Schedule for Later",
                        style: TextStyle(
                          color: Color(0xFF2D1500),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: const Text(
                        "Send now if off",
                        style: TextStyle(
                          color: Color(0xFFA89280),
                          fontSize: 13,
                        ),
                      ),
                      value: scheduleForLater,
                      activeThumbColor: Colors.white,
                      activeTrackColor: const Color(0xFF5C3A21),
                      inactiveTrackColor: const Color(0xFFEFEBE4),
                      inactiveThumbColor: Colors.white,
                      onChanged: (bool value) {
                        setState(() {
                          scheduleForLater = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          // Nút bấm Launch Campaign cố định ở đáy màn hình
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  if (_nameController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a campaign name!'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }
                  
                  final name = _nameController.text.trim();
                  Navigator.pop(context);
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Campaign "$name" launched successfully!'),
                      backgroundColor: const Color(0xFF5C3A21),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C3A21), // Nền nâu đậm
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  "Launch Campaign",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget khung viền bao quanh các nhóm form (màu trắng, bo góc 24)
  Widget _buildFormSection({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // Tiêu đề viết hoa màu xám nhạt cho từng khối danh mục
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFFA89280),
        fontWeight: FontWeight.bold,
        fontSize: 12,
        letterSpacing: 0.5,
      ),
    );
  }

  // Widget tạo ô nhập liệu màu kem nhạt đồng bộ ảnh vẽ
  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      cursorColor: const Color(0xFF5C3A21),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFFA89280), fontSize: 15),
        prefixIcon: Icon(icon, color: const Color(0xFFA89280), size: 20),
        filled: true,
        fillColor: const Color(0xFFFAF6F0), // Nền trong của ô input
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }

  // Component tạo nút chọn Channel (Có icon đi kèm)
  Widget _buildChannelChip(String label, IconData icon) {
    bool isSelected = selectedChannel == label;
    return Expanded(
      child: ChoiceChip(
        label: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? const Color(0xFFEBCBB2)
                  : const Color(0xFFA89280),
            ),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
        selected: isSelected,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF2D1500),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 13,
        ),
        selectedColor: const Color(0xFF5C3A21),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? Colors.transparent : const Color(0xFFEFEBE4),
          width: 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        showCheckmark: false,
        onSelected: (bool selected) {
          if (selected) {
            setState(() {
              selectedChannel = label;
            });
          }
        },
      ),
    );
  }

  // Component tạo nút chọn Target Audience (Chỉ có text và viền mỏng)
  Widget _buildAudienceChip(String label) {
    bool isSelected = selectedAudience == label;
    return Expanded(
      child: ChoiceChip(
        label: Center(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        selected: isSelected,
        labelStyle: TextStyle(
          color: const Color(0xFF2D1500),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        selectedColor: const Color(
          0xFFF5EFE6,
        ), // Khi chọn sẽ tô nền kem đậm hơn chút
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFF5C3A21) : const Color(0xFFEFEBE4),
          width: isSelected
              ? 1.5
              : 1, // Viền đậm màu nâu khi active giống hình vẽ mẫu
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        showCheckmark: false,
        onSelected: (bool selected) {
          if (selected) {
            setState(() {
              selectedAudience = label;
            });
          }
        },
      ),
    );
  }
}
