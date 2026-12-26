import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_assistant/core/services/thought_signature_client.dart';

void main() {
  final url = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/m:generateContent',
  );

  Map<String, dynamic> callTurn(String name, Map<String, dynamic> args) => {
    'role': 'model',
    'parts': [
      {
        'functionCall': {'name': name, 'args': args},
      },
    ],
  };

  test('puts the recorded signature back on the matching call', () async {
    final sent = <Map<String, dynamic>>[];
    final client = ThoughtSignatureClient(
      MockClient((request) async {
        sent.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'role': 'model',
                  'parts': [
                    {
                      'functionCall': {
                        'name': 'plan',
                        'args': {'steps': 2},
                        'id': 'call_1',
                      },
                      'thoughtSignature': 'sig-abc',
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      }),
    );

    await client.post(url, body: jsonEncode({'contents': []}));
    await client.post(
      url,
      body: jsonEncode({
        'contents': [
          callTurn('plan', {'steps': 2}),
        ],
      }),
    );

    final part = (sent.last['contents'] as List).first['parts'][0] as Map;
    expect(part['thoughtSignature'], 'sig-abc');
  });

  test('falls back to the validator skip for unknown calls', () async {
    late Map<String, dynamic> body;
    final client = ThoughtSignatureClient(
      MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{}', 200);
      }),
    );

    await client.post(
      url,
      body: jsonEncode({
        'contents': [
          callTurn('never_seen', {'x': 1}),
        ],
      }),
    );

    final part = (body['contents'] as List).first['parts'][0] as Map;
    expect(part['thoughtSignature'], 'skip_thought_signature_validator');
  });

  test('sends tool results as the user role', () async {
    late Map<String, dynamic> body;
    final client = ThoughtSignatureClient(
      MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{}', 200);
      }),
    );

    await client.post(
      url,
      body: jsonEncode({
        'contents': [
          {
            'role': 'function',
            'parts': [
              {
                'functionResponse': {'name': 'plan', 'response': {}},
              },
            ],
          },
        ],
      }),
    );

    expect((body['contents'] as List).first['role'], 'user');
  });
}
