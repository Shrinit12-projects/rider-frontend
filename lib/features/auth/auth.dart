import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/app_widgets.dart';
import '../home/home_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AuthController _auth;

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
    _email.text = widget.initialEmail ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await _auth.signIn(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AuthHeader(
            title: 'Welcome Back',
            subtitle: 'Continue your journey with your riding party',
          ),
          const SizedBox(height: 28),
          const _FieldLabel('Email Address'),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.mail_outline,
                color: AppColors.muted,
              ),
              hintText: 'you@example.com',
            ),
            validator: _validateEmail,
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Password'),
          Obx(
            () => TextFormField(
              controller: _password,
              obscureText: _auth.obscureSignInPassword.value,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppColors.muted,
                ),
                hintText: 'Enter your password',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleSignInPassword,
                  icon: Icon(
                    _auth.obscureSignInPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: AppColors.muted,
                  ),
                ),
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Enter your password'
                  : null,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => AppFeedback.showMessage(
                context,
                'Password reset is not available yet.',
              ),
              child: Text(
                'Forgot Password?',
                style: TextStyle(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Obx(
            () => AppPrimaryButton(
              label: 'Login',
              loading: _auth.isSigningIn.value,
              onPressed: _submit,
              icon: Icons.arrow_forward,
            ),
          ),
          const SizedBox(height: 22),
          const _OrDivider(),
          const SizedBox(height: 18),
          Row(
            children: const [
              Expanded(
                child: _SocialButton(label: 'Google', icon: Icons.g_mobiledata),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _SocialButton(label: 'Apple', icon: Icons.apple),
              ),
            ],
          ),
          const Spacer(),
          Center(
            child: _SwitchAuthText(
              prompt: 'Don’t have an account?',
              action: 'Sign Up',
              onPressed: openSignUp,
            ),
          ),
        ],
      ),
    ),
  );
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final AuthController _auth;

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await _auth.signUp(
      _name.text.trim(),
      _email.text.trim(),
      _password.text,
      _confirm.text,
    );
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AuthHeader(
            title: 'Create Account',
            subtitle: 'Start planning your next group ride',
          ),
          const SizedBox(height: 22),
          const _FieldLabel('Full Name'),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.person_outline,
                color: AppColors.muted,
              ),
              hintText: 'Your name',
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Enter your name'
                : null,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Email Address'),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.mail_outline,
                color: AppColors.muted,
              ),
              hintText: 'you@example.com',
            ),
            validator: _validateEmail,
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Password'),
          Obx(
            () => TextFormField(
              controller: _password,
              obscureText: _auth.obscureSignUpPassword.value,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppColors.muted,
                ),
                hintText: 'At least 8 characters',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleSignUpPassword,
                  icon: Icon(
                    _auth.obscureSignUpPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: AppColors.muted,
                  ),
                ),
              ),
              validator: _validatePassword,
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Confirm Password'),
          Obx(
            () => TextFormField(
              controller: _confirm,
              obscureText: _auth.obscureConfirmPassword.value,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppColors.muted,
                ),
                hintText: 'Re-enter your password',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleConfirmPassword,
                  icon: Icon(
                    _auth.obscureConfirmPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: AppColors.muted,
                  ),
                ),
              ),
              validator: (value) =>
                  value != _password.text ? 'Passwords do not match' : null,
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => AppPrimaryButton(
              label: 'Create Account',
              loading: _auth.isSigningUp.value,
              onPressed: _submit,
              icon: Icons.arrow_forward,
            ),
          ),
          const Spacer(),
          Center(
            child: _SwitchAuthText(
              prompt: 'Already have an account?',
              action: 'Login',
              onPressed: openSignIn,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        children: [
          Positioned(
            left: -90,
            right: -90,
            top: -120,
            child: SizedBox(
              height: 190,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.outline)),
                  borderRadius: BorderRadius.all(Radius.elliptical(400, 100)),
                ),
              ),
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: Get.back,
                      icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    ),
                    const AppBrand(),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight > 36
                              ? constraints.maxHeight - 36
                              : 0,
                          maxWidth: 480,
                        ),
                        child: IntrinsicHeight(child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 2),
      Text(subtitle, style: const TextStyle(color: AppColors.muted)),
    ],
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFFC8D4E0),
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
    ),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Divider(color: AppColors.outline)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'or continue with',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ),
      Expanded(child: Divider(color: AppColors.outline)),
    ],
  );
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppSecondaryButton(
    label: label,
    onPressed: () => AppFeedback.showMessage(
      context,
      '$label sign in is not available yet.',
    ),
    icon: icon,
  );
}

class _SwitchAuthText extends StatelessWidget {
  const _SwitchAuthText({
    required this.prompt,
    required this.action,
    required this.onPressed,
  });
  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text('$prompt ', style: const TextStyle(color: AppColors.muted)),
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          action,
          style: const TextStyle(
            color: AppColors.lime,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class AuthApi {
  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);

  static Future<AuthResult> signIn(String email, String password) =>
      _send('/signin', {'email': email, 'password': password});

  static Future<AuthResult> refresh(String refreshToken) =>
      _send('/refresh', {'refresh_token': refreshToken});

  static Future<AuthResult> signUp(
    String fullName,
    String email,
    String password,
    String confirmPassword,
  ) => _send('/signup', {
    'full_name': fullName,
    'email': email,
    'password': password,
    'confirm_password': confirmPassword,
  });

  static Future<AuthResult> _send(
    String path,
    Map<String, String> payload,
  ) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client
          .postUrl(Uri.parse('$_baseUrl$path'))
          .timeout(_timeout);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.write(jsonEncode(payload));
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decoder.bind(response).join().timeout(_timeout);
      Map<String, dynamic> data = {};
      var responseText = '';
      if (body.isNotEmpty) {
        responseText = body.trim();
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map<String, dynamic>) {
            data = decoded;
          }
        } on FormatException {
          data = {};
        }
      }
      final message = responseMessage(data, responseText);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthException(message, statusCode: response.statusCode);
      }
      final accessToken = data['access_token'] as String?;
      final user = data['user'];
      final fullNameFromUser = user is Map<String, dynamic>
          ? user['full_name'] as String?
          : null;
      return AuthResult(
        message,
        accessToken: accessToken,
        refreshToken: data['refresh_token'] as String?,
        fullName: fullNameFromAccessToken(accessToken) ?? fullNameFromUser,
      );
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException('The request timed out. Please try again.');
    } on SocketException {
      throw const AuthException(
        'Unable to reach the server. Check your connection.',
      );
    } on HttpException {
      throw const AuthException('A network error occurred. Please try again.');
    } finally {
      client.close(force: true);
    }
  }

  static String responseMessage(
    Map<String, dynamic> data,
    String responseText,
  ) {
    for (final key in ['message', 'detail', 'error']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    if (data.isEmpty && responseText.isNotEmpty) return responseText;
    return 'Request completed successfully.';
  }
}

class AuthResult {
  const AuthResult(
    this.message, {
    this.accessToken,
    this.refreshToken,
    this.fullName,
  });
  final String message;
  final String? accessToken;
  final String? refreshToken;
  final String? fullName;
}

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
}

String? fullNameFromAccessToken(String? token) {
  if (token == null || token.trim().isEmpty) return null;
  try {
    final segments = token.trim().split('.');
    if (segments.length != 3) return null;
    final decoded = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
    );
    if (decoded is! Map<String, dynamic>) return null;
    final value = decoded['full_name'] ?? decoded['name'];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  } on FormatException {
    return null;
  }
}

class AuthController extends GetxController {
  AuthController(this._preferences);

  static const _savedEmailKey = 'signed_in_email';
  static const _savedAccessTokenKey = 'access_token';
  static const _savedRefreshTokenKey = 'refresh_token';
  static const _savedFullNameKey = 'signed_in_full_name';
  final SharedPreferences _preferences;
  final isSigningIn = false.obs;
  final isSigningUp = false.obs;
  final obscureSignInPassword = true.obs;
  final obscureSignUpPassword = true.obs;
  final obscureConfirmPassword = true.obs;

  String? get savedEmail {
    final email = _preferences.getString(_savedEmailKey)?.trim();
    return email == null || email.isEmpty ? null : email;
  }

  String? get savedAccessToken => _preferences.getString(_savedAccessTokenKey);
  String? get savedFullName => _preferences.getString(_savedFullNameKey);
  String? get currentRefreshToken =>
      _preferences.getString(_savedRefreshTokenKey);

  Future<String> refreshAccessToken() async {
    final refreshToken = currentRefreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const AuthException('Your session expired. Please sign in again.');
    }
    final result = await AuthApi.refresh(refreshToken);
    final accessToken = result.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthException('Could not refresh your session.');
    }
    await _preferences.setString(_savedAccessTokenKey, accessToken);
    final nextRefreshToken = result.refreshToken;
    if (nextRefreshToken != null && nextRefreshToken.isNotEmpty) {
      await _preferences.setString(_savedRefreshTokenKey, nextRefreshToken);
    }
    final nextName = fullNameFromAccessToken(accessToken);
    if (nextName != null) {
      await _preferences.setString(_savedFullNameKey, nextName);
    }
    return accessToken;
  }

  Future<void> clearSession() async {
    await _preferences.remove(_savedEmailKey);
    await _preferences.remove(_savedAccessTokenKey);
    await _preferences.remove(_savedRefreshTokenKey);
    await _preferences.remove(_savedFullNameKey);
  }

  void toggleSignInPassword() => obscureSignInPassword.toggle();
  void toggleSignUpPassword() => obscureSignUpPassword.toggle();
  void toggleConfirmPassword() => obscureConfirmPassword.toggle();

  Future<void> signIn(String email, String password) async {
    if (isSigningIn.value) return;
    isSigningIn.value = true;
    try {
      final result = await AuthApi.signIn(email, password);
      await _preferences.setString(_savedEmailKey, email.trim());
      if (result.accessToken != null && result.accessToken!.isNotEmpty) {
        await _preferences.setString(_savedAccessTokenKey, result.accessToken!);
      }
      final fullName = result.fullName?.trim();
      if (fullName != null && fullName.isNotEmpty) {
        await _preferences.setString(_savedFullNameKey, fullName);
      }
      final refreshToken = result.refreshToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _preferences.setString(_savedRefreshTokenKey, refreshToken);
      }
      Get.offAll(
        () => HomeScreen(
          email: email,
          accessToken: result.accessToken,
          fullName: result.fullName,
        ),
        transition: Transition.fadeIn,
      );
      AppFeedback.showToast(
        'Welcome back',
        'You are signed in.',
        success: true,
      );
    } on AuthException catch (error) {
      AppFeedback.showToast('Sign in failed', error.message);
    } finally {
      isSigningIn.value = false;
    }
  }

  Future<void> signUp(
    String fullName,
    String email,
    String password,
    String confirmPassword,
  ) async {
    if (isSigningUp.value) return;
    isSigningUp.value = true;
    try {
      await AuthApi.signUp(fullName, email, password, confirmPassword);
      Get.off(
        () => SignInScreen(initialEmail: email),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 250),
      );
      AppFeedback.showToast(
        'Account created',
        'Registration successful. You can now sign in.',
        success: true,
      );
    } on AuthException catch (error) {
      AppFeedback.showToast('Sign up failed', error.message);
    } finally {
      isSigningUp.value = false;
    }
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

String? _validatePassword(String? value) {
  if (value == null || value.length < 8) return 'Use at least 8 characters';
  return null;
}

void openSignIn() =>
    Get.to(() => const SignInScreen(), transition: Transition.rightToLeft);
void openSignUp() =>
    Get.to(() => const SignUpScreen(), transition: Transition.rightToLeft);
