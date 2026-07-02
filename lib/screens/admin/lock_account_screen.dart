import 'package:flutter/material.dart';

class LockAccountScreen extends StatelessWidget {
  const LockAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFBF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFDFBF7),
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
        title: const Text('Customer Accounts', style: TextStyle(color: Color(0xFF2D1500), fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF5EFE6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip("All", true), _filterChip("Active", false),
                  _filterChip("Locked", false), _filterChip("Suspended", false),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildUserItem(context, "Sarah Johnson", "sarah@example.com", "24 orders", "Active", Colors.green),
                  _buildUserItem(context, "Mike Rodriguez", "mike@example.com", "18 orders", "Active", Colors.green),
                  _buildUserItem(context, "Tom Keller", "tom@example.com", "5 orders", "Locked", Colors.red),
                  _buildUserItem(context, "Lisa Monroe", "lisa@example.com", "12 orders", "Suspended", Colors.orange),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black)),
        backgroundColor: isSelected ? const Color(0xFF5C3A21) : const Color(0xFFF5EFE6),
      ),
    );
  }

  Widget _buildUserItem(BuildContext context, String name, String email, String orders, String status, Color statusColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const CircleAvatar(radius: 24, backgroundImage: NetworkImage('https://images.unsplash.com/photo-1494790108377-be9c29b29330')),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text(status, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
                Text(email, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text(orders, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.person_remove_alt_1, color: status == "Locked" ? Colors.green : Colors.red),
            onPressed: () => _showLockBottomSheet(context, name, email, orders),
          )
        ],
      ),
    );
  }

  void _showLockBottomSheet(BuildContext context, String name, String email, String orders) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(backgroundImage: NetworkImage('https://images.unsplash.com/photo-1494790108377-be9c29b29330')),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("$email · $orders"),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: ElevatedButton.icon(onPressed: (){}, icon: const Icon(Icons.lock), label: const Text("Lock"), style: ElevatedButton.styleFrom(backgroundColor: Colors.red))),
                  const SizedBox(width: 12),
                  Expanded(child: OutlinedButton.icon(onPressed: (){}, icon: const Icon(Icons.lock_open), label: const Text("Unlock"))),
                ],
              ),
              const SizedBox(height: 16),
              const Text("Reason", style: TextStyle(fontWeight: FontWeight.bold)),
              RadioListTile(value: 1, groupValue: 1, onChanged: (v){}, title: const Text("Suspicious Activity")),
              RadioListTile(value: 2, groupValue: 1, onChanged: (v){}, title: const Text("Policy Violation")),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: const Size(double.infinity, 48)),
                child: const Text("Lock Account"),
              )
            ],
          ),
        );
      },
    );
  }
}