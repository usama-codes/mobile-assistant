import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/agent/model_date.dart';

void main() {
  final friday = DateTime(2027, 1, 1, 23, 59);

  test('reads a plain time as local', () {
    expect(parseModelDate('2027-01-01T23:59:00'), friday);
  });

  test('keeps the clock time when the model marks it as UTC or offset', () {
    expect(parseModelDate('2027-01-01T23:59:00Z'), friday);
    expect(parseModelDate('2027-01-01T23:59:00.000z'), friday);
    expect(parseModelDate('2027-01-01T23:59:00+05:00'), friday);
    expect(parseModelDate('2027-01-01 23:59-0800'), friday);
  });

  test('leaves a date without a time alone', () {
    expect(parseModelDate('2027-01-01'), DateTime(2027));
  });

  test('gives null for anything else', () {
    expect(parseModelDate('Friday'), isNull);
    expect(parseModelDate(null), isNull);
  });
}
