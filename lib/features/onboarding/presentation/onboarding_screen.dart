import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/features/onboarding/presentation/onboarding_provider.dart';
import 'package:mobile_assistant/features/lock/presentation/screens/lock_screen.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final theme = Theme.of(context);

    // Watch for completion to route forward
    ref.listen<OnboardingState>(onboardingProvider, (previous, current) {
      if (current.isComplete) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LockScreen()),
        );
      }
    });

    final t = theme.textTheme;
    final cs = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      Icon(
                        Icons.offline_bolt_outlined,
                        size: 40,
                        color: cs.onSurface,
                      ),
                      const SizedBox(height: 16),
                      Text('Work offline?', style: t.headlineMedium),
                      const SizedBox(height: 12),
                      Text(
                        'Download Gemma (1.35 GB) and the assistant runs on '
                        'this phone with no internet. Use Wi-Fi; it takes a '
                        'few minutes.',
                        style: t.bodyLarge!.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'You can skip this and use your Gemini key instead, '
                        'or download later in Settings.',
                        style: t.bodyMedium,
                      ),
                      const SizedBox(height: 32),
                      if (state.error != null)
                        Material(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: cs.onErrorContainer,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    state.error!,
                                    style: t.bodyMedium!.copyWith(
                                      color: cs.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (state.isDownloading) ...[
                        Row(
                          children: [
                            Text('Downloading', style: t.titleSmall),
                            const Spacer(),
                            Text(
                              '${state.progress}%  ·  '
                              '${(1.35 * state.progress / 100).toStringAsFixed(2)} of 1.35 GB',
                              style: t.labelLarge!.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(value: state.progress / 100),
                      ],
                    ],
                  ),
                ),
              ),
              FilledButton(
                onPressed: state.isDownloading
                    ? null
                    : () =>
                          ref.read(onboardingProvider.notifier).startDownload(),
                child: Text(
                  state.error != null ? 'Try again' : 'Download model',
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: state.isDownloading
                    ? null
                    : () => ref.read(onboardingProvider.notifier).skipForNow(),
                child: const Text('Skip, use the cloud'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
