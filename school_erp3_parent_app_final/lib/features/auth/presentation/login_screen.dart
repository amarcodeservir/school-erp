// lib/features/auth/presentation/login_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'auth_controller.dart';
import '../../../core/branding/brand_logo.dart';
import '../../../core/config/app_config.dart';
import '../data/auth_repository.dart';
import '../data/user_model.dart';
import 'face_login_screen.dart' as face;

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscureText = true;

  // Resend cooldown timer
  Timer? _resendTimer;
  int _resendCountdown = 0;

  bool _isFaceLoginEnabled = false;
  bool _isOtpLoginEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkFaceLoginStatus();
    _checkOtpLoginStatus();
  }

  Future<void> _checkFaceLoginStatus() async {
    try {
      final isEnabled = await AuthRepository().checkFaceAvailability();
      if (mounted) {
        setState(() {
          _isFaceLoginEnabled = isEnabled;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Face check error: $e', Colors.red);
      }
    }
  }

  /// Show the "Login with SMS/OTP" option only when the platform has OTP login
  /// enabled. The repository call already defaults to false on any error, so a
  /// slow/failed check simply hides the button rather than flashing it.
  Future<void> _checkOtpLoginStatus() async {
    final isEnabled = await AuthRepository().checkOtpAvailability();
    if (mounted) {
      setState(() {
        _isOtpLoginEnabled = isEnabled;
      });
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendCountdown = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendCountdown = 0);
      } else {
        if (mounted) setState(() => _resendCountdown--);
      }
    });
  }

  // =========================================================================
  // OTP ACTIONS
  // =========================================================================
  Future<void> _requestOtp() async {
    FocusScope.of(context).unfocus();
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      _showSnack('Please enter your phone number or email.', Colors.orange);
      return;
    }
    await ref.read(authControllerProvider.notifier).requestOtpLogin(phone);

    // Start resend timer if OTP was sent
    final otpState = ref.read(otpLoginProvider);
    if (otpState.metadata != null && otpState.metadata!.otpSent) {
      _startResendTimer(otpState.metadata!.resendCooldown);
    }
  }

  Future<void> _verifyOtp() async {
    FocusScope.of(context).unfocus();
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      _showSnack('Please enter the OTP.', Colors.orange);
      return;
    }
    final identifier = ref.read(otpLoginProvider).identifier;
    await ref
        .read(authControllerProvider.notifier)
        .verifyOtpLogin(identifier, otp);

    // Navigate on success
    final user = ref.read(authControllerProvider).value;
    if (user != null && mounted) {
      context.go('/dashboard');
    }
  }

  Future<void> _resendOtp() async {
    try {
      await ref.read(authControllerProvider.notifier).resendOtp();
      _showSnack('OTP resent successfully.', Colors.green);
      _startResendTimer(60);
    } catch (e) {
      _showSnack(e.toString(), Colors.red);
    }
  }

  Future<void> _selectSchool(AccountInfo account) async {
    final identifier = ref.read(otpLoginProvider).identifier;
    await ref
        .read(authControllerProvider.notifier)
        .requestOtpForUser(identifier, account.userId);

    final otpState = ref.read(otpLoginProvider);
    if (otpState.metadata != null && otpState.metadata!.otpSent) {
      _startResendTimer(otpState.metadata!.resendCooldown);
    }
  }

  // =========================================================================
  // PASSWORD LOGIN
  // =========================================================================
  Future<void> _loginWithPassword() async {
    FocusScope.of(context).unfocus();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      _showSnack('Please enter username and password.', Colors.orange);
      return;
    }

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(username: username, password: password);
      if (mounted) context.go('/dashboard');
    } catch (e) {
      if (mounted) _showSnack(e.toString(), Colors.red);
    }
  }

  Future<void> _loginWithBiometrics() async {
    try {
      await ref.read(authControllerProvider.notifier).loginWithBiometrics();
      if (mounted) context.go('/dashboard');
    } catch (e) {
      if (mounted) _showSnack(e.toString(), Colors.red);
    }
  }

  void _showSnack(String msg, Color bg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));
  }

  // =========================================================================
  // BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState is AsyncLoading;
    final otpState = ref.watch(otpLoginProvider);
    final screenState = otpState.screenState;

    // Listen for errors
    ref.listen(authControllerProvider, (prev, next) {
      if (next.hasError && !next.isLoading) {
        _showSnack(next.error.toString(), Colors.red);
      }
    });

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary.withOpacity(0.8),
              theme.colorScheme.primary,
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const BrandLogo(
                  height: 120,
                ),
                const SizedBox(height: 24),
                Text(
                  AppConfig.loginSubtitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 40),

                // Dynamic content based on state
                if (screenState == LoginScreenState.otpRequest)
                  _buildOtpRequestForm(isLoading),
                if (screenState == LoginScreenState.otpVerify)
                  _buildOtpVerifyForm(isLoading, otpState),
                if (screenState == LoginScreenState.schoolPicker)
                  _buildSchoolPicker(isLoading, otpState),
                if (screenState == LoginScreenState.credentials)
                  _buildPasswordForm(isLoading, otpState.otpAvailable),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // OTP REQUEST FORM (Default Screen)
  // =========================================================================
  Widget _buildOtpRequestForm(bool isLoading) {
    return Column(
      children: [
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.text,
          decoration: _inputDecoration(
            label: 'Phone Number or Email',
            icon: Icons.phone_outlined,
          ),
          style: const TextStyle(color: Colors.white, fontSize: 18),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _requestOtp(),
        ),
        const SizedBox(height: 24),
        _buildPrimaryButton(
          isLoading: isLoading,
          label: 'Send OTP',
          icon: Icons.sms_outlined,
          onPressed: _requestOtp,
        ),
        const SizedBox(height: 32),
        _buildDivider(),
        const SizedBox(height: 16),
        // Password login link
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => ref
                  .read(authControllerProvider.notifier)
                  .switchToPasswordLogin(),
              icon: const Icon(Icons.lock_outline, color: Colors.white70, size: 18),
              label: const Text('Login with Password',
                  style: TextStyle(color: Colors.white70)),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                onPressed: _loginWithBiometrics,
                icon: const Icon(Icons.fingerprint,
                    size: 28, color: Colors.white),
                tooltip: 'Login with Biometrics',
              ),
            ),
            if (_isFaceLoginEnabled) ...[
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const face.FaceLoginScreen()),
                    );
                  },
                  icon: const Icon(Icons.face,
                      size: 28, color: Colors.white),
                  tooltip: 'Login with Face',
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // =========================================================================
  // OTP VERIFY FORM
  // =========================================================================
  Widget _buildOtpVerifyForm(bool isLoading, OtpLoginState otpState) {
    final meta = otpState.metadata;
    final channelText = meta?.channels.isNotEmpty == true
        ? meta!.channels.map((c) => c[0].toUpperCase() + c.substring(1)).join(' & ')
        : 'your registered contact';

    return Column(
      children: [
        // Channel indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline,
                  color: Colors.greenAccent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'OTP sent via $channelText to ${meta?.maskedContact ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // OTP Input
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          autofocus: true,
          textAlign: TextAlign.center,
          maxLength: 6,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              letterSpacing: 12,
              fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            counterText: '',
            hintText: '• • • • • •',
            hintStyle: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 28,
                letterSpacing: 12),
            filled: true,
            fillColor: Colors.white.withOpacity(0.2),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white, width: 2),
            ),
          ),
          onSubmitted: (_) => _verifyOtp(),
        ),
        const SizedBox(height: 24),

        _buildPrimaryButton(
          isLoading: isLoading,
          label: 'Verify & Login',
          icon: Icons.login,
          onPressed: _verifyOtp,
        ),
        const SizedBox(height: 16),

        // Resend + Back row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: () => ref
                  .read(authControllerProvider.notifier)
                  .goBackToOtpRequest(),
              icon: const Icon(Icons.arrow_back, color: Colors.white70, size: 16),
              label: const Text('Back', style: TextStyle(color: Colors.white70)),
            ),
            _resendCountdown > 0
                ? Text(
                    'Resend in ${_resendCountdown}s',
                    style: TextStyle(color: Colors.white.withOpacity(0.5)),
                  )
                : TextButton.icon(
                    onPressed: _resendOtp,
                    icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
                    label: const Text('Resend OTP',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
          ],
        ),
      ],
    );
  }

  // =========================================================================
  // SCHOOL PICKER (Multi-School)
  // =========================================================================
  Widget _buildSchoolPicker(bool isLoading, OtpLoginState otpState) {
    final accounts = otpState.metadata?.accounts ?? [];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.amberAccent, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Multiple accounts found. Please select your school:',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...accounts.map((account) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  onTap: isLoading ? null : () => _selectSchool(account),
                  leading: Icon(
                    account.userType == 'parent'
                        ? Icons.family_restroom
                        : Icons.badge_outlined,
                    color: Colors.white,
                  ),
                  title: Text(account.schoolName,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      account.userType[0].toUpperCase() +
                          account.userType.substring(1),
                      style: TextStyle(color: Colors.white.withOpacity(0.7))),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      color: Colors.white54, size: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            )),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () =>
              ref.read(authControllerProvider.notifier).goBackToOtpRequest(),
          icon: const Icon(Icons.arrow_back, color: Colors.white70, size: 16),
          label: const Text('Back', style: TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }

  // =========================================================================
  // PASSWORD FORM (Alternate)
  // =========================================================================
  Widget _buildPasswordForm(bool isLoading, bool otpAvailable) {
    return Column(
      children: [
        TextField(
          controller: _usernameController,
          keyboardType: TextInputType.text,
          decoration: _inputDecoration(
            label: 'Admission No. or Email',
            icon: Icons.person_outline,
          ),
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _passwordController,
          obscureText: _obscureText,
          decoration: _inputDecoration(
            label: 'Password',
            icon: Icons.lock_outline,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureText ? Icons.visibility_off : Icons.visibility,
                color: Colors.white70,
              ),
              onPressed: () => setState(() => _obscureText = !_obscureText),
            ),
          ),
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _buildPrimaryButton(
                isLoading: isLoading,
                label: 'Login',
                icon: Icons.login,
                onPressed: _loginWithPassword,
              ),
            ),
            if (!isLoading) ...[
              const SizedBox(width: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: _loginWithBiometrics,
                  icon: const Icon(Icons.fingerprint,
                      size: 36, color: Colors.white),
                  tooltip: 'Login with Biometrics',
                ),
              ),
              if (_isFaceLoginEnabled) ...[
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const face.FaceLoginScreen()),
                      );
                    },
                    icon: const Icon(Icons.face,
                        size: 36, color: Colors.white),
                    tooltip: 'Login with Face',
                  ),
                ),
              ],
            ],
          ],
        ),
        // SMS/OTP login is only offered when the platform has it enabled.
        if (_isOtpLoginEnabled) ...[
          const SizedBox(height: 32),
          _buildDivider(),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(top: 24.0),
            child: OutlinedButton.icon(
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).switchToOtpLogin(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.sms_outlined, size: 20),
              label: const Text(
                'LOGIN WITH SMS/OTP',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // =========================================================================
  // SHARED WIDGETS
  // =========================================================================
  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.white70),
      suffixIcon: suffixIcon,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required bool isLoading,
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    if (isLoading) {
      return const Center(
          child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white)));
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Theme.of(context).colorScheme.primary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label,
            style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('or',
              style: TextStyle(color: Colors.white.withOpacity(0.5))),
        ),
        Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
      ],
    );
  }
}