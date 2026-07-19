import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/auth_service.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final AuthService _authService = AuthService();
  final AuthRepository _authRepo = AuthRepository();
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;
  bool _accessValidated = false;
  bool _accessDenied = false;
  String? _errorMessage;
  int? _customerId;
  int? _otpId;
  String? _resetToken;

  bool get _hasMinLength => _newPasswordController.text.length >= 8;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _validateAccess());
  }

  Future<void> _validateAccess() async {
    try {
      final args = ModalRoute.of(context)?.settings.arguments;
      debugPrint('[RESET_SCREEN_ARGS] type=${args.runtimeType}');

      if (args is Map) {
        final cid = args['customerId'] as int?;
        final oid = args['otpId'] as int?;
        final token = args['resetToken'] as String?;
        debugPrint(
          '[RESET_SCREEN_ARGS] customerId=$cid otpId=$oid tokenPresent=${token != null}',
        );

        if (cid == null || oid == null || token == null) {
          debugPrint('[RESET_ACCESS_DENIED] reason=missing_args');
          _denyAccess('Invalid access. Please use the Forgot Password flow.');
          return;
        }

        debugPrint('[RESET_ACCESS_VALIDATE_START]');
        final validatedCid = await _authRepo.validateResetToken(
          customerId: cid,
          otpId: oid,
          resetToken: token,
        );
        debugPrint(
          '[RESET_ACCESS_VALIDATE_DONE] valid=${validatedCid != null}',
        );

        if (validatedCid == null) {
          debugPrint('[RESET_ACCESS_DENIED] reason=invalid_token');
          _denyAccess(
            'Invalid or expired reset session. Please request a new OTP.',
          );
          return;
        }

        if (mounted) {
          setState(() {
            _customerId = validatedCid;
            _otpId = oid;
            _resetToken = token;
            _accessValidated = true;
          });
        }
      } else {
        debugPrint('[RESET_ACCESS_DENIED] reason=args_not_map');
        _denyAccess('Invalid access. Please use the Forgot Password flow.');
      }
    } catch (error, stackTrace) {
      debugPrint('[RESET_ACCESS_ERROR] $error');
      debugPrint('[RESET_ACCESS_STACK] $stackTrace');
      _denyAccess('Something went wrong. Please try again.');
    }
  }

  void _denyAccess(String message) {
    if (!mounted) return;
    setState(() {
      _accessDenied = true;
      _errorMessage = message;
    });
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onBack() {
    // Prevent going back — user must complete reset flow
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _onResetPassword() async {
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (newPass.isEmpty || confirmPass.isEmpty) {
      setState(() => _errorMessage = 'Please fill in both password fields.');
      return;
    }
    if (!_hasMinLength) {
      setState(() => _errorMessage = 'Password must be at least 8 characters.');
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }
    if (_customerId == null || _otpId == null || _resetToken == null) {
      setState(
        () => _errorMessage = 'Session error. Please restart the reset flow.',
      );
      return;
    }
    if (_isLoading) return; // double-tap guard

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Re-validate token before reset (ensures single-use)
      final validCid = await _authRepo.validateResetToken(
        customerId: _customerId!,
        otpId: _otpId!,
        resetToken: _resetToken!,
      );

      if (!mounted) return;

      if (validCid == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Reset session expired. Please request a new OTP.';
        });
        return;
      }

      await _authService.resetPassword(
        customerId: _customerId!,
        newPassword: newPass,
      );

      if (!mounted) return;

      // Invalidate all OTPs for this customer so reset token can't be reused
      await _authRepo.invalidateAllOtps(_customerId!, 'reset_password');

      setState(() => _isLoading = false);
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showSuccessDialog();
    } catch (error, stackTrace) {
      debugPrint('[RESET_PASSWORD_ERROR] $error');
      debugPrint('[RESET_PASSWORD_STACK] $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Password Reset\nSuccessfully!',
                textAlign: TextAlign.center,
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your password has been updated. Please log in with your new password.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    // Navigate to root (AuthGate) — NOT /login.
                    // AuthGate checks session → not logged in → shows LoginScreen.
                    // After login, AuthGate rebuilds → CustomerHomeScreen.
                    Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil('/', (route) => false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Back to Login',
                    style: AppTextStyles.button.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── Still validating access token ────────────────────────────────
    if (!_accessValidated && !_accessDenied) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // ── Access denied — show error with back button ──────────────────
    if (_accessDenied) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      color: AppColors.destructive,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Access Denied',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage ?? 'Invalid access.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 240,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(
                          context,
                          '/forgot-password',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Back to Forgot Password'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // ── Access validated — show reset form ───────────────────────────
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
              const SizedBox(height: 28),
              _buildNewPasswordField(),
              const SizedBox(height: 20),
              _buildConfirmPasswordField(),
              if (_errorMessage != null) _buildError(),
              const SizedBox(height: 32),
              _buildResetButton(),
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
    return Text('Reset Password', style: AppTextStyles.pageTitle);
  }

  Widget _buildInstruction() {
    return Text(
      'Create a new password for your account. Make sure it\'s strong and secure.',
      style: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textMuted,
        height: 1.5,
      ),
    );
  }

  Widget _buildNewPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'New Password',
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
            controller: _newPasswordController,
            obscureText: !_showNewPassword,
            style: AppTextStyles.input,
            onChanged: (_) {
              setState(() {});
              if (_errorMessage != null) setState(() => _errorMessage = null);
            },
            decoration: InputDecoration(
              hintText: 'Enter new password',
              hintStyle: AppTextStyles.inputHint,
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: AppColors.textMuted,
                size: 22,
              ),
              suffixIcon: GestureDetector(
                onTap: () =>
                    setState(() => _showNewPassword = !_showNewPassword),
                child: Icon(
                  _showNewPassword ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textMuted,
                  size: 22,
                ),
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

  Widget _buildConfirmPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirm Password',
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
            controller: _confirmPasswordController,
            obscureText: !_showConfirmPassword,
            style: AppTextStyles.input,
            onChanged: (_) {
              if (_errorMessage != null) setState(() => _errorMessage = null);
            },
            decoration: InputDecoration(
              hintText: 'Re-enter new password',
              hintStyle: AppTextStyles.inputHint,
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: AppColors.textMuted,
                size: 22,
              ),
              suffixIcon: GestureDetector(
                onTap: () => setState(
                  () => _showConfirmPassword = !_showConfirmPassword,
                ),
                child: Icon(
                  _showConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: AppColors.textMuted,
                  size: 22,
                ),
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

  Widget _buildResetButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onResetPassword,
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
                'Reset Password',
                style: AppTextStyles.button.copyWith(color: AppColors.white),
              ),
      ),
    );
  }
}
