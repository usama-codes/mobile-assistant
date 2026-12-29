import 'dart:async' as async;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;

import 'model_cooldown.dart';

/// A conversation with a Gemini model through the Gemini API.
///
/// The API itself is stateless, so this keeps the turns and sends them with
/// every request. Model turns are stored exactly as they came back, which keeps
/// the thought signatures Gemini 3 needs to see again after a tool call.
class GeminiChat {
  GeminiChat({
    required String apiKey,
    required this.model,
    String? systemInstruction,
    this.tools,
    List<Content> history = const [],
    http.Client? httpClient,
  }) : _client = geminiClient(apiKey, httpClient: httpClient),
       _systemInstruction = systemInstruction == null
           ? null
           : Content(parts: [TextPart(systemInstruction)]),
       _history = [...history];

  /// The model answering now. [sendWithFallback] moves it on when one fails.
  String model;
  final List<Tool>? tools;
  final GoogleAIClient _client;
  final Content? _systemInstruction;
  final List<Content> _history;

  List<Content> get history => List.unmodifiable(_history);

  /// Sends [content] and records both it and the reply. A failed or timed-out
  /// request leaves the history as it was, so the same turn can be sent again.
  Future<GenerateContentResponse> send(
    Content content, {
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final GenerateContentResponse response;
    try {
      response = await _client.models
          .generateContent(
            model: model,
            request: GenerateContentRequest(
              contents: [..._history, content],
              systemInstruction: _systemInstruction,
              tools: tools,
            ),
          )
          .timeout(timeout);
    } on async.TimeoutException {
      modelCooldown.stalled(model);
      rethrow;
    }
    _history.add(content);
    final reply = response.candidates?.firstOrNull?.content;
    if (reply != null && reply.parts.isNotEmpty) {
      _history.add(Content(role: 'model', parts: reply.parts));
    }
    return response;
  }

  /// Like [send], but when a model fails it asks the ones after it in [models],
  /// each with its own [timeout]. Throws the last error if none of them answer.
  Future<GenerateContentResponse> sendWithFallback(
    Content content, {
    required List<String> models,
    required Duration timeout,
  }) async {
    final next = models.skip(models.indexOf(model) + 1).iterator;
    while (true) {
      try {
        return await send(content, timeout: timeout);
      } catch (e) {
        // The type only: the message could quote the request.
        debugPrint('$model failed mid-turn: ${e.runtimeType}');
        if (!next.moveNext()) rethrow;
        model = next.current;
      }
    }
  }

  void close() => _client.close();
}

/// A client for the Gemini API that authenticates with the user's own key.
///
/// It never retries: on a rate limit the package waits as long as the server
/// asks, which can use up the caller's time limit. Callers move on to the next
/// model instead.
GoogleAIClient geminiClient(String apiKey, {http.Client? httpClient}) =>
    GoogleAIClient(
      httpClient: httpClient,
      config: GoogleAIConfig.googleAI(
        authProvider: ApiKeyProvider(apiKey),
        timeout: const Duration(seconds: 60),
        retryPolicy: const RetryPolicy(maxRetries: 0),
      ),
    );

/// The tool's answer to [call], sent back to the model as a user turn.
Part functionResponsePart(FunctionCall call, Map<String, Object?> result) =>
    FunctionResponsePart(
      FunctionResponse(id: call.id, name: call.name, response: result),
    );
