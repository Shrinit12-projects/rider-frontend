import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_colors.dart';
import '../shared/widgets/app_widgets.dart';
import '../features/auth/auth.dart';
import '../features/bikes/data/bike_controller.dart';
import '../features/parties/data/party_controller.dart';
import '../features/invites/data/invite_controller.dart';
import '../features/home/home_screen.dart';
import '../features/map/map_screen.dart';
import '../features/welcome/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(WandererApp(preferences: preferences));
}

class WandererApp extends StatefulWidget {
  const WandererApp({super.key, required this.preferences});

  final SharedPreferences preferences;

  @override
  State<WandererApp> createState() => _WandererAppState();
}

class _WandererAppState extends State<WandererApp> {
  static const _shareChannel = MethodChannel('com.wanderer/location_share');

  @override
  void initState() {
    super.initState();
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'sharedText' && call.arguments is String) {
        await _openSharedMap(call.arguments as String);
        await _shareChannel.invokeMethod<void>('clearSharedText');
      }
    });
    _shareChannel.invokeMethod<String>('getInitialSharedText').then((text) {
      if (text == null || text.trim().isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openSharedMap(text));
    }).catchError((_) {});
  }

  Future<void> _openSharedMap(String text) async {
    if (!mounted || text.trim().isEmpty) return;
    Get.offAll(
      () => MapScreen(sharedText: text),
      transition: Transition.fadeIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Wanderer',
      debugShowCheckedModeBanner: false,
      initialBinding: BindingsBuilder(() {
        Get.put(AuthController(widget.preferences), permanent: true);
        Get.put(BikeController(Get.find<AuthController>()), permanent: true);
        Get.put(PartyController(Get.find<AuthController>()), permanent: true);
        Get.put(InviteController(Get.find<AuthController>()), permanent: true);
      }),
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.dark(
          primary: AppColors.lime,
          onPrimary: Colors.black,
          surface: AppColors.background,
          onSurface: Colors.white,
          onSurfaceVariant: AppColors.muted,
          outlineVariant: AppColors.outline,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.lime, width: 1.5),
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
              const AppBrand(large: true),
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
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.lime),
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
