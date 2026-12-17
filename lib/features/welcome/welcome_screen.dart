import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth.dart';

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
                            colors: [Colors.transparent, AppColors.background],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: TextButton(
                          onPressed: openSignIn,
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
                            style: TextStyle(
                              color: AppColors.muted,
                              height: 1.4,
                            ),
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
                          AppPrimaryButton(
                            label: 'Get Started',
                            onPressed: openSignUp,
                          ),
                          const SizedBox(height: 8),
                          AppSecondaryButton(
                            label: 'Log In',
                            onPressed: openSignIn,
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
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.outline),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.lime),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                text,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
