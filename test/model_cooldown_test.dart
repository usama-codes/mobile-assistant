import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/services/model_cooldown.dart';

void main() {
  const models = ['first', 'second', 'third'];
  late DateTime now;
  late ModelCooldown cooldown;

  setUp(() {
    now = DateTime(2027);
    cooldown = ModelCooldown(now: () => now);
  });

  test('keeps the given order until a model stalls', () {
    expect(cooldown.order(models), models);
  });

  test('asks a stalled model last, not never', () {
    cooldown.stalled('first');
    expect(cooldown.order(models), ['second', 'third', 'first']);
  });

  test('puts a stalled model back after five minutes', () {
    cooldown.stalled('first');
    now = now.add(const Duration(minutes: 4, seconds: 59));
    expect(cooldown.order(models).first, 'second');
    now = now.add(const Duration(seconds: 1));
    expect(cooldown.order(models), models);
  });
}
