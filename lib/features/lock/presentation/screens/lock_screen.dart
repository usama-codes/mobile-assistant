import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/features/lock/presentation/providers/lock_providers.dart';
import 'package:mobile_assistant/main.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _checking = false;
  bool _failed = false;

  void _open() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
  }

  Future<void> _unlock() async {
    setState(() {
      _checking = true;
      _failed = false;
    });
    final ok = await ref.read(lockProvider.notifier).checkAuth();
    if (!mounted) return;
    if (ok) {
      _open();
    } else {
      setState(() {
        _checking = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(lockProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    ref.listen(lockProvider, (previous, next) {
      if (next.value == true) _open();
    });

    final busy = authState.isLoading || _checking;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Icon(Icons.lock_outline_rounded, size: 40, color: cs.onSurface),
              const SizedBox(height: 16),
              Text('Mobile Assistant is locked', style: t.headlineMedium),
              const SizedBox(height: 8),
              Text(
                _failed
                    ? 'That did not work. Try again.'
                    : 'Use your fingerprint or screen lock to open it.',
                style: t.bodyLarge!.copyWith(
                  color: _failed ? cs.error : cs.onSurfaceVariant,
                ),
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: busy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.onPrimary,
                          ),
                        )
                      : const Icon(Icons.fingerprint_rounded),
                  label: const Text('Unlock'),
                  onPressed: busy ? null : _unlock,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
