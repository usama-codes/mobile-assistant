import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/services/feedback_links.dart';

void main() {
  test('fills in the version and mode on the problem form', () {
    final uri = issueFormUri(
      template: 'bug_report.yml',
      version: '1.0.0',
      inferenceStrategy: 'hybrid',
    );
    expect(uri.path, '/usama-codes/mobile-assistant/issues/new');
    expect(uri.queryParameters, {
      'template': 'bug_report.yml',
      'version': '1.0.0',
      'mode': 'Hybrid',
    });
  });

  test('leaves out what it does not know', () {
    final uri = issueFormUri(template: 'suggestion.yml');
    expect(uri.queryParameters, {'template': 'suggestion.yml'});
  });
}
