import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assistant/core/agent/action_extractor.dart';
import 'package:mobile_assistant/core/services/inference_service.dart';
import 'package:mobile_assistant/core/services/local_embedding_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  final service = LocalEmbeddingService.instance;

  setUp(() {
    root = Directory.systemTemp.createTempSync('offline_model');
    for (final name in ['docs', 'support/models']) {
      Directory('${root.path}/$name').createSync(recursive: true);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => call.method == 'getApplicationSupportDirectory'
              ? '${root.path}/support'
              : '${root.path}/docs',
        );
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('a reply does not wait for the search model while offline, and only '
      'one download runs', () async {
    final offline = Completer<TaskStatus>();
    var downloads = 0;
    service.download = (_) {
      downloads++;
      return offline.future;
    };

    for (var i = 0; i < 2; i++) {
      expect(
        await service.embed('hello').timeout(const Duration(seconds: 2)),
        isNull,
      );
    }
    await pumpEventQueue();
    expect(downloads, 1);

    // After a failure the next message may try again.
    offline.complete(TaskStatus.failed);
    await pumpEventQueue();
    await service.embed('hello');
    await pumpEventQueue();
    expect(downloads, 2);
  });

  test('token vectors are averaged without padding and scaled to length 1', () {
    final v = LocalEmbeddingService.meanPool(
      [
        [6.0, 0.0],
        [0.0, 8.0],
        [99.0, 99.0],
      ],
      [1, 1, 0],
    );
    expect(v[0], closeTo(0.6, 1e-9));
    expect(v[1], closeTo(0.8, 1e-9));
  });

  test('a plain question is not turned into a task', () {
    expect(isPlainQuestion('What is the notice period in my lease?'), isTrue);
    expect(isPlainQuestion('میرا کرایہ کتنا ہے؟'), isTrue);
    expect(isPlainQuestion('Can you remind me to call Sara?'), isFalse);
    expect(isPlainQuestion('Remind me to call Sara tomorrow'), isFalse);
  });

  test('the downloaded Gemma file is found after a restart', () async {
    expect(await InferenceService.findModelFile(), isNull);
    final file = File(
      '${root.path}/support/models/${InferenceService.modelFileName}',
    )..writeAsStringSync('model');
    expect((await InferenceService.findModelFile())?.path, file.path);
  });
}
