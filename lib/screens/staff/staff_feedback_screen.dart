import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/staff_feedback_provider.dart';

class StaffFeedbackScreen extends StatelessWidget {
  const StaffFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffFeedbackProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Customer Feedback', style: AppTextStyles.sectionTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => p.load(),
          ),
        ],
      ),
      body: p.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (p.summary.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _card(
                            'Average',
                            '${(p.summary['average'] as num).toStringAsFixed(1)}',
                            Icons.star,
                            const Color(0xFFF4B83F),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _card(
                            'Total',
                            '${p.summary['totalCount']}',
                            Icons.reviews,
                            AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: List.generate(5, (i) {
                        final rating = 5 - i;
                        return GestureDetector(
                          onTap: () => p.setFilter(
                            p.filterRating == rating ? null : rating,
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: p.filterRating == rating
                                  ? AppColors.primary
                                  : AppColors.input,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$rating★',
                              style: TextStyle(
                                color: p.filterRating == rating
                                    ? AppColors.white
                                    : AppColors.text,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => p.search(v),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.input,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: p.feedbacks.isEmpty
                      ? Center(
                          child: Text(
                            'No feedback.',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => p.load(),
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: p.feedbacks.length,
                            itemBuilder: (_, i) {
                              final f = p.feedbacks[i];
                              return Card(
                                color: AppColors.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            '${f['customer_name']}',
                                            style: AppTextStyles.labelMedium
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          const Spacer(),
                                          Row(
                                            children: List.generate(
                                              5,
                                              (j) => Icon(
                                                j < (f['rating'] as int)
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                size: 14,
                                                color: const Color(0xFFF4B83F),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${f['product_name'] ?? 'Product'} · #${f['order_code']}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      if (f['comment'] != null &&
                                          (f['comment'] as String)
                                              .isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          '"${f['comment']}"',
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(color: AppColors.text),
                                        ),
                                      ] else
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                          ),
                                          child: Text(
                                            'No written comment',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                                  color: AppColors.textMuted,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                          ),
                                        ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (f['created_at'] as String).substring(
                                          0,
                                          10,
                                        ),
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _card(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
