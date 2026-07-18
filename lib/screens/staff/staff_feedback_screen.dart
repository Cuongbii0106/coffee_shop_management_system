import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class StaffFeedbackScreen extends StatelessWidget {
  const StaffFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Customer Feedback',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        automaticallyImplyLeading: false, // Assume it might be opened via bottom nav
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildRatingSummary(),
          const SizedBox(height: 24),
          _buildReviewCard(
            name: 'Sarah J.',
            date: 'Dec 14',
            product: 'Classic Latte',
            rating: 5,
            review: 'Perfect balance of espresso and milk. Always consistent!',
            avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100',
          ),
          const SizedBox(height: 16),
          _buildReviewCard(
            name: 'Mike R.',
            date: 'Dec 12',
            product: 'Hazelnut Cappuccino',
            rating: 4,
            review: 'Great taste, would love more hazelnut flavor.',
            avatarUrl: 'https://images.unsplash.com/photo-1599566150163-29194dcaad36?w=100',
          ),
          const SizedBox(height: 16),
          _buildReviewCard(
            name: 'Emma W.',
            date: 'Dec 10',
            product: 'Caramel Frappe',
            rating: 5,
            review: 'So refreshing! The caramel swirl is to die for.',
            avatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=100',
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildRatingSummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            children: [
              const Text(
                '4.7',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              Row(
                children: List.generate(5, (index) {
                  return Icon(
                    index < 4 ? Icons.star : Icons.star_half,
                    color: Colors.orange,
                    size: 16,
                  );
                }),
              ),
              const SizedBox(height: 4),
              const Text(
                '124 reviews',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(width: 32),
          Expanded(
            child: Column(
              children: [
                _buildRatingBar(5, 0.68, '68%'),
                const SizedBox(height: 4),
                _buildRatingBar(4, 0.20, '20%'),
                const SizedBox(height: 4),
                _buildRatingBar(3, 0.08, '8%'),
                const SizedBox(height: 4),
                _buildRatingBar(2, 0.03, '3%'),
                const SizedBox(height: 4),
                _buildRatingBar(1, 0.01, '1%'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingBar(int stars, double fraction, String percent) {
    return Row(
      children: [
        Text(
          '$stars',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.star, color: Colors.orange, size: 10),
        const SizedBox(width: 8),
        Expanded(
          child: LinearProgressIndicator(
            value: fraction,
            backgroundColor: AppColors.background,
            color: Colors.orange[300],
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 28,
          child: Text(
            percent,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewCard({
    required String name,
    required String date,
    required String product,
    required int rating,
    required String review,
    required String avatarUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: NetworkImage(avatarUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      product,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (index) {
              return Icon(
                index < rating ? Icons.star : Icons.star_border,
                color: Colors.orange,
                size: 16,
              );
            }),
          ),
          const SizedBox(height: 12),
          Text(
            review,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.text,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.reply, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                'Reply',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

