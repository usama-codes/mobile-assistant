import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/services/inference_service.dart';
import 'package:mobile_assistant/core/services/profile_service.dart';
import 'package:mobile_assistant/features/lock/presentation/screens/lock_screen.dart';
import 'package:mobile_assistant/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mobile_assistant/features/settings/presentation/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/main.dart';
import 'package:mobile_assistant/shared/models/user_profile.dart';

class AccountSetupScreen extends ConsumerStatefulWidget {
  const AccountSetupScreen({super.key});

  @override
  ConsumerState<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends ConsumerState<AccountSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _apiKeyController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final profile = UserProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
    );

    await ProfileService.instance.saveProfile(profile);
    final settings = await ref.read(settingsProvider.future);
    final onboardingComplete = await ProfileService.instance
        .isOnboardingComplete();

    if (!mounted) return;

    if (InferenceService.instance.isLocalModelLoaded || onboardingComplete) {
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
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            children: [
              Text('Welcome', style: t.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Tell me what to call you. Everything you add stays on this '
                'phone.',
                style: t.bodyLarge!.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Your name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _apiKeyController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Gemini API key (optional)',
                  helperText:
                      'A free key from Google AI Studio turns on cloud replies.',
                  helperMaxLines: 2,
                ),
                validator: (v) {
                  final k = v?.trim() ?? '';
                  if (k.isEmpty) return null;
                  if (!k.startsWith('AI') || k.length < 39) {
                    return 'Gemini keys start with "AI" and are 39 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _isLoading ? null : _saveAndContinue,
                child: _isLoading
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.onPrimary,
                        ),
                      )
                    : const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
