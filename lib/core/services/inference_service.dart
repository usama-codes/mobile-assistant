import 'dart:async';
import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart' hide Tool;
import 'package:flutter_gemma_mediapipe/flutter_gemma_mediapipe.dart';
import 'package:googleai_dart/googleai_dart.dart' hide File;
import 'package:mobile_assistant/core/services/analytics_service.dart';
import 'package:mobile_assistant/core/services/gemini_chat.dart';
import 'package:mobile_assistant/core/services/local_embedding_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum InferenceStrategy { cloudOnly, localOnly, hybrid }

class InferenceResponse {
  // Used to continue function call loops

  InferenceResponse({
    this.text,
    this.functionCalls = const [],
    this.isLocal = false,
    this.cloudSession,
  });
  final String? text;
  final List<FunctionCall> functionCalls;
  final bool isLocal;
  final GeminiChat? cloudSession;
}

class InferenceService {
  InferenceService._internal();
  static final InferenceService instance = InferenceService._internal();

  InferenceStrategy strategy = InferenceStrategy.hybrid;
  bool isLocalModelLoaded = false;
  Future<void>? _warmUp;

  static const modelFileName = 'gemma-2b-it-cpu-int4.bin';

  /// Lightweight check — does NOT load Gemma. Used at startup to see if the
  /// model happens to be cached from a prior session.
  Future<void> initialize() async {
    isLocalModelLoaded = FlutterGemma.hasActiveModel();
    logger.i('Gemma model cached: $isLocalModelLoaded');
  }

  /// Set up the Gemma plugin and find a model downloaded earlier. This only
  /// registers the file; the weights load on the first reply. Runs once, and
  /// every caller waits for that same run. A failed run can be retried.
  Future<void> warmUp() => _warmUp ??= _initializeGemma();

  Future<void> _initializeGemma() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentFileType =
          prefs.getString('flutter.active_inference_file_type') ??
          prefs.getString('active_inference_file_type');
      if (currentFileType != 'binary') {
        logger.w(
          'Found incompatible active_inference_file_type=$currentFileType in SharedPreferences. Clearing before initialization.',
        );
        await prefs.remove('active_inference_file_type');
        await prefs.remove('flutter.active_inference_file_type');
        await prefs.remove('flutter.active_inference_model_type');
        await prefs.remove('active_inference_filename');
        await prefs.remove('flutter.active_inference_filename');
        await prefs.remove('active_inference_source');
        await prefs.remove('flutter.active_inference_source');
      }

      logger.i('Loading Gemma model (first use)...');
      await FlutterGemma.initialize(
        inferenceEngines: [const MediaPipeEngine()],
      );

      // The plugin only looks in the documents folder after a restart, but
      // downloads are stored in the support folder, so register it again.
      if (!FlutterGemma.hasActiveModel()) {
        final file = await findModelFile();
        if (file != null) await _register(file);
      }

      isLocalModelLoaded = FlutterGemma.hasActiveModel();
      logger.i('Gemma model loaded: $isLocalModelLoaded');
    } catch (e, st) {
      _warmUp = null;
      logger.e(
        'Failed to initialize local Gemma model',
        error: e,
        stackTrace: st,
      );
      isLocalModelLoaded = false;
    }
  }

  /// Every place a downloaded model may be: older versions of the app used
  /// the documents folder.
  static Future<List<File>> _modelLocations() async => [
    File(
      p.join((await getApplicationDocumentsDirectory()).path, modelFileName),
    ),
    File(
      p.join(
        (await getApplicationSupportDirectory()).path,
        'models',
        modelFileName,
      ),
    ),
  ];

  /// The downloaded model, or null when there is none.
  static Future<File?> findModelFile() async {
    for (final file in await _modelLocations()) {
      if (file.existsSync()) return file;
    }
    return null;
  }

  static Future<void> _register(File file) => FlutterGemma.installModel(
    modelType: ModelType.gemmaIt,
    fileType: ModelFileType.binary,
  ).fromFile(file.path).install();

  /// Make a freshly downloaded model usable. The plugin must be set up first.
  Future<void> installModelFile(String path) async {
    await warmUp();
    await _register(File(path));
    isLocalModelLoaded = true;
    // Offline replies also search memories and documents; fetch that small
    // model while there is a connection.
    unawaited(LocalEmbeddingService.instance.ensureReady());
  }

  /// Remove the model from the phone. The file itself must go too, or the
  /// next start would find it and turn it back on.
  Future<void> deleteModel() async {
    isLocalModelLoaded = false;
    for (final file in await _modelLocations()) {
      if (file.existsSync()) await file.delete();
    }
    await warmUp();
    isLocalModelLoaded = false;
    if (await FlutterGemma.isModelInstalled(modelFileName)) {
      await FlutterGemma.uninstallModel(modelFileName);
    }
  }

  /// Run a single local generation with a system instruction and prompt,
  /// returning the raw text. Used by structured extraction (ActionExtractor).
  ///
  /// Always local — never touches cloud APIs. Returns null when the model
  /// is not loaded or generation fails.
  Future<String?> generateLocalOnly({
    required String systemInstruction,
    required String prompt,
  }) async {
    if (!isLocalModelLoaded || !FlutterGemma.hasActiveModel()) {
      logger.w('generateLocalOnly: no active local model');
      return null;
    }

    try {
      final model = await FlutterGemma.getActiveModel();
      final chat = await model.createChat();
      try {
        await chat.addQueryChunk(
          Message(
            text: 'System instruction: $systemInstruction\n\n$prompt',
            isUser: true,
          ),
        );
        final response = await chat.generateChatResponse();
        if (response is TextResponse) {
          return response.token;
        }
        return null;
      } finally {
        await chat.close();
      }
    } catch (e, st) {
      logger.e('generateLocalOnly failed', error: e, stackTrace: st);
      return null;
    }
  }

  Future<InferenceResponse> generateChatResponse({
    required List<Content> chatHistory,
    required Content prompt,
    required String systemInstruction,
    required String cloudModelName,
    required String cloudApiKey,
    List<Tool>? tools,
    GeminiChat? existingCloudSession,
  }) async {
    final useLocal =
        strategy == InferenceStrategy.localOnly ||
        (strategy == InferenceStrategy.hybrid && isLocalModelLoaded);

    if (useLocal && isLocalModelLoaded) {
      try {
        final localText = await _generateLocalResponse(
          chatHistory,
          prompt,
          systemInstruction,
        );
        return InferenceResponse(text: localText, isLocal: true);
      } catch (e) {
        if (strategy == InferenceStrategy.localOnly) rethrow;
        logger.w('Local inference failed, falling back to cloud.', error: e);
      }
    } else if (strategy == InferenceStrategy.localOnly) {
      throw Exception(
        'Local Gemma model is not loaded. Download it in settings or switch to Hybrid/Cloud mode.',
      );
    }

    return _generateCloudResponse(
      chatHistory,
      prompt,
      systemInstruction,
      cloudModelName,
      cloudApiKey,
      tools,
      existingCloudSession,
    );
  }

  Future<String> _generateLocalResponse(
    List<Content> chatHistory,
    Content prompt,
    String systemInstruction,
  ) async {
    if (!FlutterGemma.hasActiveModel()) return '';

    final model = await FlutterGemma.getActiveModel();
    final chat = await model.createChat();

    final messages = <Message>[];
    bool firstUser = true;
    for (final content in chatHistory) {
      final text = content.parts
          .whereType<TextPart>()
          .map((e) => e.text)
          .join(' ')
          .trim();
      if (text.isNotEmpty) {
        final isUser = content.role == 'user';
        if (isUser && firstUser) {
          messages.add(
            Message(
              text: 'System instruction: $systemInstruction\n\n$text',
              isUser: true,
            ),
          );
          firstUser = false;
        } else {
          messages.add(Message(text: text, isUser: isUser));
        }
      }
    }

    final promptText = prompt.parts
        .whereType<TextPart>()
        .map((e) => e.text)
        .join(' ')
        .trim();
    if (firstUser) {
      messages.add(
        Message(
          text: 'System instruction: $systemInstruction\n\n$promptText',
          isUser: true,
        ),
      );
    } else {
      messages.add(Message(text: promptText, isUser: true));
    }

    logger.i(
      'Running local inference with Gemma (prompt length: ${promptText.length})',
    );

    try {
      for (final msg in messages) {
        await chat.addQueryChunk(msg);
      }
      final response = await chat.generateChatResponse();
      if (response is TextResponse) {
        return response.token;
      }
      return '';
    } finally {
      await chat.close();
    }
  }

  Future<InferenceResponse> _generateCloudResponse(
    List<Content> chatHistory,
    Content prompt,
    String systemInstruction,
    String modelName,
    String apiKey,
    List<Tool>? tools,
    GeminiChat? existingSession,
  ) async {
    final session =
        existingSession ??
        GeminiChat(
          apiKey: apiKey,
          model: modelName,
          systemInstruction: systemInstruction,
          tools: tools,
          history: chatHistory,
        );

    logger.i('Running cloud inference with $modelName');
    final GenerateContentResponse response;
    try {
      response = await session.send(
        prompt,
        timeout: const Duration(seconds: 30),
      );
    } catch (_) {
      if (existingSession == null) session.close();
      rethrow;
    }

    return InferenceResponse(
      text: response.text,
      functionCalls: response.functionCalls,
      cloudSession: session,
    );
  }
}
