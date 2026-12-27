import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/core/services/profile_service.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/account/presentation/account_setup_screen.dart';
import 'package:mobile_assistant/features/lock/presentation/screens/lock_screen.dart';
import 'package:mobile_assistant/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mobile_assistant/features/settings/presentation/settings_provider.dart';
import 'package:mobile_assistant/main.dart';
import 'package:mobile_assistant/shared/widgets/specimen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const Duration _splashDuration = Duration(milliseconds: 1300);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    });
    _routeToNextScreen();
  }

  Future<void> _routeToNextScreen() async {
    final started = DateTime.now();

    final isAccountCreated = await ProfileService.instance.isAccountCreated();
    final isOnboardingComplete = await ProfileService.instance
        .isOnboardingComplete();

    // settingsProvider contains app lock setting
    final settings = await ref.read(settingsProvider.future);

    // Let the splash animation play out before navigating.
    final elapsed = DateTime.now().difference(started);
    if (elapsed < _splashDuration) {
      await Future.delayed(_splashDuration - elapsed);
    }

    if (!mounted) return;

    if (!isAccountCreated) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AccountSetupScreen()),
      );
    } else if (isOnboardingComplete) {
      if (settings.isAppLockEnabled) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LockScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sp = Specimen.of(context);
    final t = Theme.of(context).textTheme;
    double seg(double from, double to) =>
        ((_controller.value - from) / (to - from)).clamp(0.0, 1.0);

    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final rise = Curves.easeOutCubic.transform(seg(0, 0.35));
            final close = Curves.easeOutCubic.transform(seg(0.3, 0.65));
            final stamp = Curves.easeOutBack.transform(seg(0.6, 0.9));
            return Opacity(
              opacity: rise,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - rise)),
                child: SizedBox(
                  width: 288,
                  child: CustomPaint(
                    foregroundPainter: LabelOutlinePainter(
                      color: Color.lerp(sp.pending, cs.onSurface, close)!,
                      solid: close,
                    ),
                    child: Material(
                      color: sp.label,
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const KindSwatch(kind: ItemKind.note),
                                const Spacer(),
                                Opacity(
                                  opacity: seg(0.6, 0.7),
                                  child: Transform.scale(
                                    scale: 1.35 - 0.35 * stamp,
                                    child: const FilingStamp(
                                      text: 'ON THIS PHONE',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text('Mobile Assistant', style: t.headlineSmall),
                            const SizedBox(height: 4),
                            Text(
                              'Say it plainly. Check it. Keep it.',
                              style: t.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
