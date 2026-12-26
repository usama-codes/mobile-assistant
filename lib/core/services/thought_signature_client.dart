import 'dart:convert';

import 'package:http/http.dart' as http;

/// Keeps Gemini 3 tool calls working with `google_generative_ai`.
///
/// Gemini 3 models attach a `thoughtSignature` to every function call they
/// return. They reject the next request in the conversation if that call
/// comes back without its signature (HTTP 400, "Function call is missing a
/// thought_signature"). The `google_generative_ai` package drops the field
/// when it parses a response, so every tool loop would fail on its second
/// round trip.
///
/// The package also sends tool results with the role `function`, which
/// Gemini 3 rejects ("Please use a valid role: user, model"), so this client
/// rewrites that role to `user`.
///
/// This client sits under the SDK. It records signatures from
/// `generateContent` responses and puts them back on matching function
/// calls in later requests. If a signature is unknown (for example, history
/// rebuilt after an app restart), it sends the validator-skip value Google
/// documents for this case.
class ThoughtSignatureClient extends http.BaseClient {
  ThoughtSignatureClient([http.Client? inner])
    : _inner = inner ?? http.Client();

  final http.Client _inner;

  static const _skipValidator = 'skip_thought_signature_validator';
  static const _maxRemembered = 200;

  /// Signatures keyed by function name and arguments. Shared across clients
  /// because each chat turn builds a new model.
  static final Map<String, String> _signatures = {};

  static String _key(Map<String, dynamic> functionCall) =>
      '${functionCall['name']}|${jsonEncode(functionCall['args'] ?? const {})}';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var outgoing = request;
    if (request is http.Request && request.body.isNotEmpty) {
      final patched = _patchRequest(request.body);
      if (patched != null) {
        outgoing = http.Request(request.method, request.url)
          ..headers.addAll(request.headers)
          ..body = patched;
      }
    }

    final response = await _inner.send(outgoing);
    if (!request.url.path.endsWith(':generateContent')) return response;

    final bytes = await response.stream.toBytes();
    if (response.statusCode == 200) _record(bytes);
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  /// Returns the patched body, or null when nothing needed changing.
  String? _patchRequest(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final contents = decoded['contents'];
    if (contents is! List) return null;

    var changed = false;
    for (final content in contents) {
      if (content is! Map<String, dynamic>) continue;
      if (content['role'] == 'function') {
        content['role'] = 'user';
        changed = true;
      }
      final parts = content['parts'];
      if (parts is! List) continue;

      final callParts = parts
          .whereType<Map<String, dynamic>>()
          .where((p) => p['functionCall'] is Map<String, dynamic>)
          .toList();
      if (callParts.isEmpty) continue;

      for (final part in callParts) {
        if (part['thoughtSignature'] != null) continue;
        final known =
            _signatures[_key(part['functionCall'] as Map<String, dynamic>)];
        if (known != null) {
          part['thoughtSignature'] = known;
          changed = true;
        }
      }
      // Parallel calls carry one signature, on the first call of the turn.
      if (callParts.every((p) => p['thoughtSignature'] == null)) {
        callParts.first['thoughtSignature'] = _skipValidator;
        changed = true;
      }
    }
    return changed ? jsonEncode(decoded) : null;
  }

  void _record(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) return;
      final candidates = decoded['candidates'];
      if (candidates is! List) return;
      for (final candidate in candidates.whereType<Map<String, dynamic>>()) {
        final content = candidate['content'];
        if (content is! Map<String, dynamic>) continue;
        final parts = content['parts'];
        if (parts is! List) continue;
        for (final part in parts.whereType<Map<String, dynamic>>()) {
          final call = part['functionCall'];
          final signature = part['thoughtSignature'];
          if (call is Map<String, dynamic> && signature is String) {
            if (_signatures.length >= _maxRemembered) {
              _signatures.remove(_signatures.keys.first);
            }
            _signatures[_key(call)] = signature;
          }
        }
      }
    } on FormatException {
      // Not JSON; leave it to the SDK to report.
    }
  }

  @override
  void close() => _inner.close();
}
