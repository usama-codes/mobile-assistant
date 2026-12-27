import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assistant/core/agent/tools/document_tool.dart';
import 'package:mobile_assistant/core/services/ocr_service.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/documents/presentation/providers/document_providers.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

enum _Source { camera, gallery, file }

/// Adds a document to the Vault straight from a scan, a photo or a file:
/// pick a source, read its text, let the user name it, then save it
/// encrypted on the phone.
Future<void> addDocument(BuildContext context, WidgetRef ref) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, icon, label) in const [
            (_Source.camera, Icons.document_scanner_outlined, 'Scan a page'),
            (_Source.gallery, Icons.photo_library_outlined, 'Photo of a page'),
            (
              _Source.file,
              Icons.insert_drive_file_outlined,
              'PDF or text file',
            ),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(ctx, value),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return;

  final picked = await _pick(source);
  if (picked == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  String text;
  try {
    text = await _withProgress(
      context,
      'Reading the text…',
      () => _extractText(picked, isImage: source != _Source.file),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not read that file: $e')),
    );
    return;
  }
  if (!context.mounted) return;
  if (text.trim().isEmpty) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'No text found. Try a sharper photo, or a PDF that has real text.',
        ),
      ),
    );
    return;
  }

  final title = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SaveSheet(
      text: text,
      suggestedTitle: _suggestTitle(
        picked,
        text,
        isImage: source != _Source.file,
      ),
    ),
  );
  if (title == null || !context.mounted) return;

  try {
    await _withProgress(
      context,
      'Saving…',
      () => DocumentTool().execute('create_document', {
        'title': title,
        'content': text,
        'folder': 'general',
        'original_source': source == _Source.file ? 'file' : 'scan',
      }),
    );
    await ref.read(documentNotifierProvider.notifier).loadDocuments();
    messenger.showSnackBar(SnackBar(content: Text('Saved “$title”')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not save it: $e')));
  }
}

Future<String?> _pick(_Source source) async {
  if (source == _Source.file) {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt', 'md', 'csv'],
    );
    return result?.files.single.path;
  }
  final image = await ImagePicker().pickImage(
    source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
    imageQuality: 85,
  );
  return image?.path;
}

Future<String> _extractText(String path, {required bool isImage}) async {
  if (isImage) return OCRService.extractTextFromImage(path);
  if (path.toLowerCase().endsWith('.pdf')) {
    final document = PdfDocument(inputBytes: await File(path).readAsBytes());
    try {
      return PdfTextExtractor(document).extractText();
    } finally {
      document.dispose();
    }
  }
  return File(path).readAsString();
}

String _suggestTitle(String path, String text, {required bool isImage}) {
  if (!isImage) {
    final name = path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }
  final firstLine = text
      .split('\n')
      .map((l) => l.trim())
      .firstWhere((l) => l.length >= 3, orElse: () => '');
  if (firstLine.isEmpty) {
    return 'Scan ${DateFormat('d MMM').format(DateTime.now())}';
  }
  return firstLine.length > 60 ? firstLine.substring(0, 60) : firstLine;
}

/// Runs [task] behind a small blocking dialog so the user knows to wait.
Future<T> _withProgress<T>(
  BuildContext context,
  String message,
  Future<T> Function() task,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await task();
  } finally {
    navigator.pop();
  }
}

class _SaveSheet extends StatefulWidget {
  const _SaveSheet({required this.text, required this.suggestedTitle});
  final String text;
  final String suggestedTitle;

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  late final _title = TextEditingController(text: widget.suggestedTitle);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    Navigator.pop(context, title);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final words = widget.text.trim().split(RegExp(r'\s+')).length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Save to Vault', style: t.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 16),
          Text(
            '${NumberFormat.decimalPattern().format(words)} words found',
            style: AppTheme.typedKey(context),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.3,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: cs.outlineVariant),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Text(
                  widget.text.trim(),
                  style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Encrypted and stored on this phone. In Hybrid or Cloud mode, asking about it sends its text to Gemini.',
                  style: t.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}
