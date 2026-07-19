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
  // Single controller — backspace + paste work naturally
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final AuthRepository _repo = AuthRepository();

  static const int _totalSeconds = 300; // 5 minutes
  int _remainingSeconds = _totalSeconds;
  Timer? _timer;
  bool _isExpired = false;
  bool _isLoading = false;
  bool _isResending = false;
  bool _otpDialogShown = false;
  String? _errorMessage;
  String _maskedContact = '';
  int? _customerId;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final args = ModalRoute.of(context)?.settings.arguments;
      debugPrint('[OTP_SCREEN_ARGS] type=${args.runtimeType}');
      if (args is Map) {
        final destination = args['destination'] as String? ?? '';
        final rawOtp = args['rawOtp'] as String?;
        final cid = args['customerId'] as int?;
        debugPrint(
          '[OTP_SCREEN_ARGS] customerId=$cid challengeId=${args['challengeId']}',
        );
        setState(() {
          _customerId = cid;
          _maskedContact = _maskContact(destination);
        });
        // Show demo OTP here — AFTER navigation to this screen, only once
        if (kDebugMode && rawOtp != null && !_otpDialogShown) {
          _otpDialogShown = true;
          _showDemoOtp(rawOtp);
        }
      } else {
        debugPrint('[OTP_SCREEN_ARGS] Invalid args type');
        setState(() => _maskedContact = 'sa***@email.com');
      }
    });
  }

  void _showDemoOtp(String rawOtp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _onVerifyOtp() async {
    final rawOtp = _otpController.text.trim();

    if (rawOtp.isEmpty) {
      setState(() => _errorMessage = 'Enter the verification code.');
      return;
    }
    if (rawOtp.length < 6) {
      setState(() => _errorMessage = 'Enter all 6 digits.');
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
    if (_isLoading) return; // double-tap guard

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('[OTP_VERIFY_START] length=${rawOtp.length}');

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

      final result = await _repo.verifyOtp(otp: otp, rawOtp: rawOtp);

      if (!mounted) return;

      debugPrint(
        '[OTP_VERIFY_RESULT] success=${result != null} resetTokenPresent=${result != null}',
      );

      if (result != null) {
        setState(() => _isLoading = false);
        _otpController.clear();
        debugPrint(
          '[OTP_NAVIGATE_RESET] customerId=$_customerId otpId=${result.otpId} tokenPresent=true',
        );
        Navigator.pushReplacementNamed(
          context,
          '/reset-password',
          arguments: {
            'customerId': _customerId!,
            'otpId': result.otpId,
            'resetToken': result.resetToken,
          },
        );
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Invalid verification code.';
        });
      }
    } catch (error, stackTrace) {
      debugPrint('[OTP_VERIFY_ERROR] $error');
      debugPrint('[OTP_VERIFY_STACK] $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  Future<void> _onResendCode() async {
    if (_customerId == null || _isResending) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final customer = await _repo.findById(_customerId!);
      if (customer != null) {
        final rawOtp = await _repo.createOtp(
          customerId: _customerId!,
          destination: customer.email,
          purpose: 'reset_password',
        );

        if (!mounted) return;

        // Clear + restart
        _otpController.clear();
        _focusNode.requestFocus();
        _startTimer();

        // Show new demo OTP in debug mode
        if (kDebugMode) {
          _showDemoOtp(rawOtp);
        }
      }
    } catch (error, stackTrace) {
      debugPrint('[OTP_RESEND_ERROR] $error');
      debugPrint('[OTP_RESEND_STACK] $stackTrace');
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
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
              _buildOtpInput(),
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

  /// Single TextField controlled by one TextEditingController.
  /// Six visual boxes rendered from the controller text.
  Widget _buildOtpInput() {
    final digits = _otpController.text.padRight(6).split('').take(6).toList();
    final hasError = _errorMessage != null;

    return Column(
      children: [
        // Hidden real TextField for keyboard input
        SizedBox(
          height: 0,
          child: Opacity(
            opacity: 0,
            child: TextFormField(
              controller: _otpController,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 6,
              autofocus: true,
              enableSuggestions: false,
              autocorrect: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (value) {
                setState(() {
                  if (_errorMessage != null) _errorMessage = null;
                });
                if (value.length == 6) {
                  _focusNode.unfocus();
                }
              },
              buildCounter:
                  (
                    _, {
                    required int currentLength,
                    required bool isFocused,
                    required int? maxLength,
                  }) => const SizedBox.shrink(),
            ),
          ),
        ),

        // Visible OTP boxes
        GestureDetector(
          onTap: () => _focusNode.requestFocus(),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(6, (index) {
              final isFocused =
                  _focusNode.hasFocus && index == _otpController.text.length;
              final isFilled = index < _otpController.text.length;

              return Container(
                width: 48,
                height: 60,
                decoration: BoxDecoration(
                  color: hasError
                      ? AppColors.destructive.withValues(alpha: 0.05)
                      : AppColors.input,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isFocused
                        ? AppColors.primary
                        : hasError
                        ? AppColors.destructive
                        : Colors.transparent,
                    width: isFocused
                        ? 2
                        : hasError
                        ? 1.5
                        : 0,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  isFilled ? digits[index] : (isFocused ? '|' : ''),
                  style: TextStyle(
                    color: isFocused
                        ? AppColors.primary
                        : const Color(0xFF3B2418),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }),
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
        onTap: _isResending ? null : _onResendCode,
        child: _isResending
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : RichText(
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
