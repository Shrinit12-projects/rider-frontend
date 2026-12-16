import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _lime = Color(0xFF8BEA22);
const _background = Color(0xFF0D1117);
const _surface = Color(0xFF1C222C);
const _muted = Color(0xFF9EB4C7);
const _outline = Color(0xFF29313D);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(WandererApp(preferences: preferences));
}

class WandererApp extends StatelessWidget {
  const WandererApp({super.key, required this.preferences});

  final SharedPreferences preferences;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Wanderer',
      debugShowCheckedModeBanner: false,
      initialBinding: BindingsBuilder(() {
        Get.put(AuthController(preferences), permanent: true);
      }),
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.dark(
          primary: _lime,
          onPrimary: Colors.black,
          surface: _background,
          onSurface: Colors.white,
          onSurfaceVariant: _muted,
          outlineVariant: _outline,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _lime, width: 1.5),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        final auth = Get.find<AuthController>();
        final email = auth.savedEmail;
        if (email != null) {
          Get.off(
            () => HomeScreen(
              email: email,
              accessToken: auth.savedAccessToken,
              fullName: auth.savedFullName,
            ),
            transition: Transition.fadeIn,
          );
        } else {
          Get.off(() => const WelcomeScreen(), transition: Transition.fadeIn);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/rider_splash.jpeg', fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x2210161B), Color(0x3310161B), Color(0xE60B1016)],
              stops: [0, .45, 1],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 48),
              const _Brand(large: true),
              const Spacer(),
              Text(
                'FIND YOUR PEOPLE.\nFIND YOUR ROAD.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  letterSpacing: 3,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 132,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: Color(0x6639434F),
                  valueColor: AlwaysStoppedAnimation<Color>(_lime),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ],
    ),
  );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) {
          final compactHeight = viewport.maxHeight < 700;
          return Column(
            children: [
              Expanded(
                flex: compactHeight ? 4 : 5,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/rider_splash.jpeg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, .28),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, _background],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: TextButton(
                          onPressed: _openSignIn,
                          child: const Text('Skip'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: compactHeight ? 7 : 8,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Good Rides Are Better Together.',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Bring your crew together, explore new roads, and make every ride one to remember.',
                            style: TextStyle(color: _muted, height: 1.4),
                          ),
                          const SizedBox(height: 16),
                          const _FeatureCard(
                            icon: Icons.near_me_outlined,
                            title: 'Your Crew, In Sync',
                            text:
                                'See your friends on the map, stay together, and enjoy the ride.',
                          ),
                          const SizedBox(height: 10),
                          const _FeatureCard(
                            icon: Icons.bluetooth,
                            title: 'Every Ride, A Story',
                            text:
                                'Save your routes, favourite stops, and memories along the way.',
                          ),
                          const SizedBox(height: 16),
                          _PrimaryButton(
                            label: 'Get Started',
                            onPressed: _openSignUp,
                          ),
                          const SizedBox(height: 8),
                          _SecondaryButton(
                            label: 'Log In',
                            onPressed: _openSignIn,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: _outline),
    ),
    child: Row(
      children: [
        Icon(icon, color: _lime),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(text, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );
}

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
              prefixIcon: const Icon(Icons.mail_outline, color: _muted),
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
                prefixIcon: const Icon(Icons.lock_outline, color: _muted),
                hintText: 'Enter your password',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleSignInPassword,
                  icon: Icon(
                    _auth.obscureSignInPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: _muted,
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
              onPressed: () =>
                  _showMessage(context, 'Password reset is not available yet.'),
              child: Text(
                'Forgot Password?',
                style: TextStyle(color: _lime, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          Obx(
            () => _PrimaryButton(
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
              onPressed: _openSignUp,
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
              prefixIcon: const Icon(Icons.person_outline, color: _muted),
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
              prefixIcon: const Icon(Icons.mail_outline, color: _muted),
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
                prefixIcon: const Icon(Icons.lock_outline, color: _muted),
                hintText: 'At least 8 characters',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleSignUpPassword,
                  icon: Icon(
                    _auth.obscureSignUpPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: _muted,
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
                prefixIcon: const Icon(Icons.lock_outline, color: _muted),
                hintText: 'Re-enter your password',
                suffixIcon: IconButton(
                  onPressed: _auth.toggleConfirmPassword,
                  icon: Icon(
                    _auth.obscureConfirmPassword.value
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: _muted,
                  ),
                ),
              ),
              validator: (value) =>
                  value != _password.text ? 'Passwords do not match' : null,
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => _PrimaryButton(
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
              onPressed: _openSignIn,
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
                  border: Border(bottom: BorderSide(color: _outline)),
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
                    const _Brand(),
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
      Text(subtitle, style: const TextStyle(color: _muted)),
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _lime,
        foregroundColor: Colors.black,
        disabledBackgroundColor: _lime.withValues(alpha: .65),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      child: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.black,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 20),
                ],
              ],
            ),
    ),
  );
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: _surface,
        foregroundColor: Colors.white,
        side: const BorderSide(color: _outline),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 7)],
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

class _Brand extends StatelessWidget {
  const _Brand({this.large = false});
  final bool large;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xCC1C222C),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: _outline),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/images/motorcycle.svg',
          width: large ? 32 : 19,
          height: large ? 32 : 19,
          colorFilter: const ColorFilter.mode(_lime, BlendMode.srcIn),
          semanticsLabel: 'Motorcycle',
        ),
        const SizedBox(width: 6),
        Text(
          'Wanderer',
          style: TextStyle(
            fontSize: large ? 25 : 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Divider(color: _outline)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'or continue with',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ),
      Expanded(child: Divider(color: _outline)),
    ],
  );
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _SecondaryButton(
    label: label,
    onPressed: () =>
        _showMessage(context, '$label sign in is not available yet.'),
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
      Text('$prompt ', style: const TextStyle(color: _muted)),
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          action,
          style: const TextStyle(color: _lime, fontWeight: FontWeight.w800),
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
      final message = _responseMessage(data, responseText);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthException(message);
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
        fullName: _fullNameFromAccessToken(accessToken) ?? fullNameFromUser,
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

  static String _responseMessage(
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
  const AuthException(this.message);
  final String message;
}

String? _fullNameFromAccessToken(String? token) {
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
      _showToast('Welcome back', 'You are signed in.', success: true);
    } on AuthException catch (error) {
      _showToast('Sign in failed', error.message);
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
      _showToast(
        'Account created',
        'Registration successful. You can now sign in.',
        success: true,
      );
    } on AuthException catch (error) {
      _showToast('Sign up failed', error.message);
    } finally {
      isSigningUp.value = false;
    }
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.email,
    this.accessToken,
    this.fullName,
  });

  final String email;
  final String? accessToken;
  final String? fullName;

  String get _displayName {
    final nameFromToken = _fullNameFromAccessToken(accessToken);
    final resolvedName = (nameFromToken ?? fullName)?.trim();
    if (resolvedName != null && resolvedName.isNotEmpty) return resolvedName;
    final name = email.split('@').first.trim();
    if (name.isEmpty) return 'Rider';
    final first = name.split(RegExp(r'[._-]')).first;
    return '${first[0].toUpperCase()}${first.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openProfile(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _surface,
                            border: Border.all(color: _outline),
                          ),
                          child: const Icon(Icons.person, color: _muted),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hey $_displayName',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              'Ready for your next ride?',
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const _OnlinePill(),
                      const SizedBox(width: 8),
                      _MailButton(
                        onTap: () => _showMessage(
                          context,
                          'You have 3 unread messages.',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RoundIconButton(
                        icon: Icons.notifications_none,
                        onTap: () => _showMessage(
                          context,
                          'Notifications are coming soon.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _HomeActionButton(
                    primary: true,
                    icon: Icons.add_road,
                    label: 'Start a New Ride',
                    onTap: () =>
                        _showMessage(context, 'Ride creation is coming soon.'),
                  ),
                  const SizedBox(height: 8),
                  _HomeActionButton(
                    icon: Icons.groups,
                    label: 'My Parties & Invite Code',
                    onTap: () =>
                        _showMessage(context, 'Parties are coming soon.'),
                  ),
                  const SizedBox(height: 26),
                  const Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Total Distance',
                          value: '0 km',
                          icon: Icons.speed,
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Total Rides',
                          value: '0',
                          icon: Icons.motorcycle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 27),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Active Ride',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _showMessage(
                          context,
                          'Your active rides will appear here.',
                        ),
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  const _EmptyCard(
                    icon: Icons.route_outlined,
                    title: 'No active ride',
                    message:
                        'Start a ride with your crew and it will show up here.',
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Upcoming & Recent',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  const _EmptyCard(
                    icon: Icons.event_note_outlined,
                    title: 'No rides yet',
                    message:
                        'Your upcoming and completed rides will appear here.',
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _HomeNavigationBar(onProfileTap: _openProfile),
    );
  }

  void _openProfile() {
    Get.to(
      () => ProfileScreen(
        email: email,
        accessToken: accessToken,
        fullName: fullName,
      ),
      transition: Transition.rightToLeft,
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.email,
    this.accessToken,
    this.fullName,
  });

  final String email;
  final String? accessToken;
  final String? fullName;

  String get _displayName {
    final name = (_fullNameFromAccessToken(accessToken) ?? fullName)?.trim();
    if (name != null && name.isNotEmpty) return name;
    final localPart = email.split('@').first.trim();
    if (localPart.isEmpty) return 'Rider';
    return localPart[0].toUpperCase() + localPart.substring(1);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Profile',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x2221C786),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 12,
                            color: Color(0xFF21C786),
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Online',
                            style: TextStyle(
                              color: Color(0xFF21C786),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _outline),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _background,
                          border: Border.all(color: _lime, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 38,
                          color: _muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _displayName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bike details not added',
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: _outline, height: 1),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Expanded(
                            child: _ProfileStat(value: '0', label: 'Trips'),
                          ),
                          Expanded(
                            child: _ProfileStat(
                              value: '0 km',
                              label: 'Distance',
                            ),
                          ),
                          Expanded(
                            child: _ProfileStat(value: '0', label: 'Party'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _outline),
                  ),
                  child: Column(
                    children: [
                      _ProfileMenuTile(
                        icon: Icons.motorcycle,
                        title: 'Bike Details',
                        onTap: () => _showMessage(
                          context,
                          'Bike details are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.explore_outlined,
                        title: 'Yet To Conquer',
                        onTap: () => _showMessage(
                          context,
                          'Ride goals are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.mail_outline,
                        title: 'Ride & Party Invites',
                        onTap: () =>
                            _showMessage(context, 'Invites are coming soon.'),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.bluetooth,
                        title: 'Offline Maps & Mesh',
                        iconColor: const Color(0xFF39B8FF),
                        onTap: () => _showMessage(
                          context,
                          'Offline maps are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.health_and_safety_outlined,
                        title: 'Safety & Emergency Contacts',
                        iconColor: const Color(0xFFFF8048),
                        onTap: () => _showMessage(
                          context,
                          'Safety settings are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.tune,
                        title: 'App Preferences & Units',
                        iconColor: _muted,
                        onTap: () => _showMessage(
                          context,
                          'App preferences are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.logout,
                        title: 'Logout',
                        iconColor: const Color(0xFFFF5364),
                        titleColor: const Color(0xFFFF5364),
                        showDivider: false,
                        onTap: () async {
                          await Get.find<AuthController>().clearSession();
                          Get.offAll(
                            () => const WelcomeScreen(),
                            transition: Transition.fadeIn,
                          );
                          _showToast('Logged out', 'You have been signed out.');
                        },
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
    ],
  );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = _lime,
    this.titleColor = Colors.white,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color iconColor;
  final Color titleColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: titleColor, size: 22),
              ],
            ),
          ),
        ),
      ),
      if (showDivider) const Divider(height: 1, color: _outline),
    ],
  );
}

class _MailButton extends StatelessWidget {
  const _MailButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 42,
    height: 42,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: _RoundIconButton(icon: Icons.mail_outline, onTap: onTap),
        ),
        Positioned(
          top: -3,
          right: -2,
          child: Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _lime,
              shape: BoxShape.circle,
            ),
            child: const Text(
              '3',
              style: TextStyle(
                color: Colors.black,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _OnlinePill extends StatelessWidget {
  const _OnlinePill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _outline),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi, size: 14, color: _lime),
        SizedBox(width: 5),
        Text(
          'Online',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _surface,
    shape: const CircleBorder(side: BorderSide(color: _outline)),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20)),
    ),
  );
}

class _HomeActionButton extends StatelessWidget {
  const _HomeActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? _lime : _surface,
    borderRadius: BorderRadius.circular(28),
    child: InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 18, color: primary ? Colors.black : _lime),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: primary ? Colors.black : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward,
                size: 18,
                color: primary ? Colors.black : _muted,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
            ),
            Icon(icon, size: 15, color: _lime),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: _outline),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _lime, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HomeNavigationBar extends StatelessWidget {
  const _HomeNavigationBar({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: _outline)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home,
              label: 'Home',
              selected: true,
              onTap: () {},
            ),
            _NavItem(
              icon: Icons.route_outlined,
              label: 'Trips',
              onTap: () => _showMessage(context, 'Trips are coming soon.'),
            ),
            _NavItem(
              icon: Icons.map_outlined,
              label: 'Map',
              onTap: () => _showMessage(context, 'The map is coming soon.'),
            ),
            _NavItem(
              icon: Icons.person_outline,
              label: 'Profile',
              onTap: onProfileTap,
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: selected ? _lime : _muted),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: selected ? _lime : _muted,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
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
  if (value == null || value.length < 8) {
    return 'Use at least 8 characters';
  }
  return null;
}

void _openSignIn() {
  Get.to(() => const SignInScreen(), transition: Transition.rightToLeft);
}

void _openSignUp() {
  Get.to(() => const SignUpScreen(), transition: Transition.rightToLeft);
}

void _showMessage(BuildContext context, String message) {
  _showToast('Wanderer', message);
}

void _showToast(String title, String message, {bool success = false}) {
  Get.closeAllSnackbars();
  Get.snackbar(
    title,
    message,
    snackPosition: SnackPosition.TOP,
    snackStyle: SnackStyle.FLOATING,
    backgroundColor: _surface,
    colorText: Colors.white,
    borderColor: _outline,
    borderWidth: 1,
    borderRadius: 14,
    margin: const EdgeInsets.all(16),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    duration: const Duration(seconds: 2),
    maxWidth: 480,
    shouldIconPulse: false,
    icon: Icon(
      success ? Icons.check_circle_outline : Icons.info_outline,
      color: success ? _lime : _muted,
    ),
    titleText: Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
    messageText: Text(
      message,
      style: const TextStyle(color: _muted, fontSize: 13, height: 1.3),
    ),
  );
}
