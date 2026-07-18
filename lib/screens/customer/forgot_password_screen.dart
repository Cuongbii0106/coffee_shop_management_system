import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _onSendOtp() async {
    final input = _emailController.text.trim();
    if (input.isEmpty) {
      setState(
        () => _errorMessage = 'Please enter your email or phone number.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final customer = await _authService.findAccountForReset(input);

      if (!mounted) return;

      if (customer == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Account not found.';
        });
        return;
      }

      if (!customer.isActive) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'This account is currently unavailable. Please contact support.';
        });
        return;
      }

      // Create OTP
      final rawOtp = await _authService.createOtpForReset(customer);

      if (!mounted) return;

      setState(() => _isLoading = false);

      // Show demo OTP in debug mode
      if (kDebugMode) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('🔧 Demo OTP'),
            content: Text(
              'OTP code: $rawOtp\n\nThis dialog only appears in debug mode.\nIn production, the OTP would be sent via email/SMS.',
              style: AppTextStyles.bodyMedium,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }

      // Navigate to OTP screen
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/enter-otp',
          arguments: {'customerId': customer.id, 'destination': customer.email},
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _buildBackButton(),
              const SizedBox(height: 40),
              _buildHeader(),
              const SizedBox(height: 12),
              _buildInstruction(),
              const SizedBox(height: 32),
              _buildInputField(),
              if (_errorMessage != null) _buildError(),
              const SizedBox(height: 32),
              _buildSendOtpButton(),
              const SizedBox(height: 24),
              _buildBackToLogin(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTap: _onBack,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(Icons.arrow_back, color: AppColors.text, size: 22),
      ),
    );
  }

  Widget _buildHeader() {
    return Text('Forgot Password', style: AppTextStyles.pageTitle);
  }

  Widget _buildInstruction() {
    return Text(
      'Enter your email address or phone number and we\'ll send you a verification code to reset your password.',
      style: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textMuted,
        height: 1.5,
      ),
    );
  }

  Widget _buildInputField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Email or Phone',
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
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: AppTextStyles.input,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
            decoration: InputDecoration(
              hintText: 'you@example.com or +1 234 567 8900',
              hintStyle: AppTextStyles.inputHint,
              prefixIcon: const Icon(
                Icons.email_outlined,
                color: AppColors.textMuted,
                size: 22,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: AppColors.destructive,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.destructive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendOtpButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onSendOtp,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : Text(
                'Send OTP',
                style: AppTextStyles.button.copyWith(color: AppColors.white),
              ),
      ),
    );
  }

  Widget _buildBackToLogin() {
    return Center(
      child: GestureDetector(
        onTap: () => Navigator.pushReplacementNamed(context, '/login'),
        child: RichText(
          text: TextSpan(
            text: 'Remember your password? ',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
            children: [
              TextSpan(text: 'Back to Login', style: AppTextStyles.link),
            ],
          ),
        ),
      ),
    );
  }
}
