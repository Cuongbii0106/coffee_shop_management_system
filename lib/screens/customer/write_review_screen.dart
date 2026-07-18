import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/order_item_model.dart';
import '../../data/repositories/order_repository.dart';
import '../../providers/review_provider.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final OrderRepository _orderRepo = OrderRepository();
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  int? _orderId;
  int? _productId;
  OrderItemModel? _item;
  bool _isLoading = true;
  String? _loadError;

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Average';
      case 4:
        return 'Good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap to rate';
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cid = await SessionManager.getCustomerId();
      if (cid == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map) {
        _orderId = args['orderId'] as int?;
        _productId = args['productId'] as int?;
      }
      if (_orderId == null || _productId == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _loadError = 'Invalid review request.';
          });
        }
        return;
      }
      // Load order item snapshot
      final items = await _orderRepo.getOrderItems(_orderId!);
      _item = items.where((i) => i.productId == _productId).firstOrNull;
      // Load review state
      await context.read<ReviewProvider>().loadReviewState(
        cid,
        _orderId!,
        _productId!,
      );
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context))
      Navigator.pop(context);
    else
      Navigator.pushReplacementNamed(context, '/order-history');
  }

  Future<void> _onSubmit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final rp = context.read<ReviewProvider>();
    final ok = await rp.submitReview(
      orderId: _orderId!,
      productId: _productId!,
      rating: _rating,
      comment: _commentController.text.trim().isEmpty
          ? null
          : _commentController.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      setState(() {}); // show success state
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(rp.errorMessage ?? 'Failed to submit review.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.destructive,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null || _item == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Write Review')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.destructive,
              ),
              const SizedBox(height: 16),
              Text(
                _loadError ?? 'Product not found.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.destructive,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _onBack, child: const Text('Go Back')),
            ],
          ),
        ),
      );
    }

    final rp = context.watch<ReviewProvider>();
    final alreadyReviewed = rp.existingFeedback != null;

    if (alreadyReviewed) {
      return _buildReviewedScreen(rp);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: GestureDetector(
          onTap: _onBack,
          child: const Icon(Icons.close, color: AppColors.text),
        ),
        title: Text(
          'Write a Review',
          style: AppTextStyles.sectionTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductInfo(),
              const SizedBox(height: 28),
              _buildStars(),
              const SizedBox(height: 28),
              _buildComment(),
              const SizedBox(height: 32),
              _buildSubmit(rp),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewedScreen(ReviewProvider rp) {
    final fb = rp.existingFeedback!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: GestureDetector(
          onTap: _onBack,
          child: const Icon(Icons.close, color: AppColors.text),
        ),
        title: Text(
          'Your Review',
          style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 56,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Reviewed!',
                style: AppTextStyles.pageTitle.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < fb.rating ? Icons.star : Icons.star_border,
                    color: const Color(0xFFF4B83F),
                    size: 24,
                  ),
                ),
              ),
              if (fb.comment != null && fb.comment!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  '"${fb.comment}"',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _onBack,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Done'),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductInfo() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              _item!.productImagePath ?? '',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 72,
                height: 72,
                color: AppColors.muted,
                child: const Icon(
                  Icons.coffee,
                  color: AppColors.textMuted,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _item!.productName,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_item!.sizeName} · ${_item!.sugarLevel} · ${_item!.iceLevel}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStars() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            5,
            (i) => GestureDetector(
              onTap: () => setState(() => _rating = i + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  i < _rating ? Icons.star : Icons.star_border,
                  size: 48,
                  color: i < _rating
                      ? const Color(0xFFF4B83F)
                      : AppColors.muted,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: _rating > 0
                ? const Color(0xFFF4B83F).withValues(alpha: 0.1)
                : AppColors.input,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _ratingLabel,
            style: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: _rating > 0
                  ? const Color(0xFFB8860B)
                  : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComment() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Review',
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.input,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TextField(
            controller: _commentController,
            maxLines: 5,
            maxLength: 1000,
            style: AppTextStyles.input,
            decoration: InputDecoration(
              hintText: 'Share your experience...',
              hintStyle: AppTextStyles.inputHint,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmit(ReviewProvider rp) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: rp.isSubmitting ? null : _onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: rp.isSubmitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : const Text('Submit Review'),
      ),
    );
  }
}
