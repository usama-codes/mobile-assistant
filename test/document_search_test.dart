import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/agent/tools/document_tool.dart';

void main() {
  const text = 'zz-vault-test\nZZ Test Gym Membership\nMonthly fee: 3,500';

  test('finds words inside the document, not only the exact phrase', () {
    expect(documentMatchScore('zz gym', text), 2);
    expect(documentMatchScore('GYM fee', text), 2);
  });

  test('ranks closer matches higher and ignores unrelated text', () {
    expect(
      documentMatchScore('gym monthly fee', text),
      greaterThan(documentMatchScore('gym contract', text)),
    );
    expect(documentMatchScore('passport', text), 0);
    expect(documentMatchScore('art', 'department'), 0);
  });

  test('works for Urdu', () {
    expect(documentMatchScore('کرایہ', 'مکان کا کرایہ'), 1);
  });
}
