import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_assistant/core/services/gemini_chat.dart';
import 'package:mobile_assistant/core/services/model_cooldown.dart';

void main() {
  test('sends the thought signature back with the tool result', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      final reply = bodies.length == 1
          ? {
              'role': 'model',
              'parts': [
                {
                  'functionCall': {
                    'name': 'create_task',
                    'args': {'title': 'Call mum'},
                  },
                  'thoughtSignature': 'c2lnbmF0dXJl',
                },
              ],
            }
          : {
              'role': 'model',
              'parts': [
                {'text': 'Added.'},
              ],
            };
      return http.Response(
        jsonEncode({
          'candidates': [
            {'content': reply, 'finishReason': 'STOP'},
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final chat = GeminiChat(
      apiKey: 'test-key',
      model: 'gemini-test',
      systemInstruction: 'Be brief.',
      httpClient: client,
    );

    final first = await chat.send(Content.text('Remind me to call mum'));
    expect(first.functionCalls.single.name, 'create_task');

    final second = await chat.send(
      Content.user([
        functionResponsePart(first.functionCalls.single, {'result': 'ok'}),
      ]),
    );
    expect(second.text, 'Added.');

    final contents = bodies[1]['contents'] as List<dynamic>;
    expect(contents, hasLength(3));
    final modelTurn = contents[1] as Map<String, dynamic>;
    expect(modelTurn['role'], 'model');
    final callPart = (modelTurn['parts'] as List<dynamic>).single as Map;
    expect(callPart['thoughtSignature'], 'c2lnbmF0dXJl');
    final toolTurn = contents[2] as Map<String, dynamic>;
    expect(toolTurn['role'], 'user');
    expect(
      ((toolTurn['parts'] as List).single as Map)['functionResponse']['name'],
      'create_task',
    );
    expect(bodies[0]['systemInstruction'], isNotNull);
    expect(chat.history, hasLength(4));
  });

  test('a failed request leaves the history unchanged', () async {
    final chat = GeminiChat(
      apiKey: 'test-key',
      model: 'gemini-test',
      httpClient: MockClient((_) async => http.Response('{}', 400)),
    );
    await expectLater(chat.send(Content.text('hi')), throwsA(anything));
    expect(chat.history, isEmpty);
  });

  test('gives up at once on a rate limit so the next model can try', () async {
    var requests = 0;
    final chat = GeminiChat(
      apiKey: 'test-key',
      model: 'gemini-test',
      httpClient: MockClient((_) async {
        requests++;
        return http.Response('{}', 429, headers: {'retry-after': '40'});
      }),
    );
    await expectLater(
      chat.send(Content.text('hi')).timeout(const Duration(seconds: 2)),
      throwsA(isA<RateLimitException>()),
    );
    expect(requests, 1);
  });

  group('sendWithFallback', () {
    const models = ['first', 'second', 'third'];
    setUp(modelCooldown.clear);
    http.Response reply(String text) => http.Response(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'role': 'model',
              'parts': [
                {'text': text},
              ],
            },
          },
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

    test(
      'asks the next model when one stalls, without repeating the turn',
      () async {
        final asked = <String>[];
        final chat = GeminiChat(
          apiKey: 'test-key',
          model: 'first',
          httpClient: MockClient((request) async {
            asked.add(request.url.pathSegments.last.split(':').first);
            if (asked.length == 1) {
              await Future<void>.delayed(const Duration(milliseconds: 200));
              return reply('too late');
            }
            return reply('on time');
          }),
        );
        final response = await chat.sendWithFallback(
          Content.text('hi'),
          models: models,
          timeout: const Duration(milliseconds: 100),
        );
        expect(response.text, 'on time');
        expect(asked, ['first', 'second']);
        expect(chat.model, 'second');
        expect(modelCooldown.order(models), ['second', 'third', 'first']);
        // The late reply from the first model must not slip into the history.
        await Future<void>.delayed(const Duration(milliseconds: 250));
        expect(chat.history, hasLength(2));
      },
    );

    test('throws once every model has failed', () async {
      var requests = 0;
      final chat = GeminiChat(
        apiKey: 'test-key',
        model: 'second',
        httpClient: MockClient((_) async {
          requests++;
          return http.Response('{}', 503);
        }),
      );
      await expectLater(
        chat.sendWithFallback(
          Content.text('hi'),
          models: models,
          timeout: const Duration(seconds: 2),
        ),
        throwsA(anything),
      );
      expect(requests, 2);
      expect(chat.history, isEmpty);
      // A quick error is not a stall.
      expect(modelCooldown.order(models), models);
    });
  });
}
