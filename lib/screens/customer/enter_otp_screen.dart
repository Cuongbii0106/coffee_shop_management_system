import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/repositories/auth_repository.dart';

class EnterOtpScreen extends StatefulWidget {
  const EnterOtpScreen({super.key});

  @override
  State<EnterOtpScreen> createState() => _EnterOtpScreenState();
}

class _EnterOtpScreenState extends State<EnterOtpScreen> {
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final AuthRepository _repo = AuthRepository();

  static const int _totalSeconds = 300; // 5 minutes
  int _remainingSeconds = _totalSeconds;
  Timer? _timer;
  bool _isExpired = false;
  bool _isLoading = false;
  String? _errorMessage;
  String _maskedContact = '';
  int? _customerId;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map) {
        final destination = args['destination'] as String? ?? '';
        setState(() {
          _customerId = args['customerId'] as int?;
          _maskedContact = _maskContact(destination);
        });
      } else {
        setState(() => _maskedContact = 'sa***@email.com');
      }
    });
  }

  String _maskContact(String contact) {
    if (contact.contains('@')) {
      final parts = contact.split('@');
      final name = parts[0];
      if (name.length <= 2) return '${name[0]}***@${parts[1]}';
      return '${name.substring(0, 2)}***@${parts[1]}';
    }
    if (contact.length <= 4) {
      return '***${contact.substring(contact.length - 1)}';
    }
    return '${contact.substring(0, 3)}****${contact.substring(contact.length - 2)}';
  }

  void _startTimer() {
    _timer?.cancel();
    _remainingSeconds = _totalSeconds;
    _isExpired = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        setState(() {
          _isExpired = true;
          _errorMessage = 'OTP code has expired. Please request a new one.';
        });
      }
    });
  }

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _onVerifyOtp() async {
    final rawOtp = _otpControllers.map((c) => c.text).join();
    if (rawOtp.length < 6) {
      setState(() => _errorMessage = 'Please enter the complete 6-digit code.');
      return;
    }
    if (_isExpired) {
      setState(
        () => _errorMessage = 'OTP code has expired. Please request a new one.',
      );
      return;
    }
    if (_customerId == null) {
      setState(
        () => _errorMessage = 'Session error. Please go back and try again.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final otp = await _repo.findLatestOtp(
        customerId: _customerId!,
        purpose: 'reset_password',
      );

      if (!mounted) return;

      if (otp == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Invalid or expired verification code.';
        });
        return;
      }

      final isValid = await _repo.verifyOtp(otp: otp, rawOtp: rawOtp);

      if (!mounted) return;

      if (isValid) {
        setState(() => _isLoading = false);
        Navigator.pushReplacementNamed(
          context,
          '/reset-password',
          arguments: _customerId,
        );
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Invalid or expired verification code.';
        });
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

  Future<void> _onResendCode() async {
    if (_customerId == null) return;

    setState(() => _errorMessage = null);

    for (final c in _otpControllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
    _startTimer();

    try {
      final customer = await _repo.findById(_customerId!);
      if (customer != null) {
        final rawOtp = await _repo.createOtp(
          customerId: _customerId!,
          destination: customer.email,
          purpose: 'reset_password',
        );

        if (kDebugMode && mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('🔧 Demo OTP'),
              content: Text(
                'OTP code: $rawOtp\n\nThis dialog only appears in debug mode.',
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
      }
    } catch (_) {
      // Silently fail — the timer will show the OTP is still valid
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Verification code resent.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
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
              _buildOtpBoxes(),
              if (_errorMessage != null) _buildError(),
              const SizedBox(height: 12),
              _buildTimer(),
              const SizedBox(height: 32),
              _buildVerifyButton(),
              const SizedBox(height: 20),
              _buildResendCode(),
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
    return Text('Enter OTP', style: AppTextStyles.pageTitle);
  }

  Widget _buildInstruction() {
    return RichText(
      text: TextSpan(
        text: 'We\'ve sent a 6-digit verification code to ',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textMuted,
          height: 1.5,
        ),
        children: [
          TextSpan(
            text: _maskedContact,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpBoxes() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(6, (index) {
        return SizedBox(
          width: 48,
          height: 60,
          child: TextField(
            controller: _otpControllers[index],
            focusNode: _focusNodes[index],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (value) => _onOtpChanged(value, index),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: _errorMessage != null
                  ? AppColors.destructive.withValues(alpha: 0.05)
                  : AppColors.input,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(
            _isExpired ? Icons.timer_off : Icons.error_outline,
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

  Widget _buildTimer() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: _remainingSeconds <= 60
              ? AppColors.destructive.withValues(alpha: 0.1)
              : AppColors.input,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 18,
              color: _remainingSeconds <= 60
                  ? AppColors.destructive
                  : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              _formattedTime,
              style: AppTextStyles.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: _remainingSeconds <= 60
                    ? AppColors.destructive
                    : AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onVerifyOtp,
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
                'Verify OTP',
                style: AppTextStyles.button.copyWith(color: AppColors.white),
              ),
      ),
    );
  }

  Widget _buildResendCode() {
    return Center(
      child: GestureDetector(
        onTap: _onResendCode,
        child: RichText(
          text: TextSpan(
            text: 'Didn\'t receive the code? ',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
            children: [
              TextSpan(text: 'Resend code', style: AppTextStyles.link),
            ],
          ),
        ),
      ),
    );
  }
}
