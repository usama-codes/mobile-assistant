import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/chat/presentation/chat_provider.dart';
import 'package:mobile_assistant/features/chat/presentation/providers/voice_provider.dart';
import 'package:mobile_assistant/features/chat/presentation/widgets/action_confirmation_card.dart';
import 'package:mobile_assistant/features/chat/presentation/widgets/agent_action_card.dart';
import 'package:mobile_assistant/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:mobile_assistant/features/chat/presentation/widgets/message_bubble.dart';
import 'package:mobile_assistant/shared/models/agent_step.dart';
import 'package:mobile_assistant/shared/models/chat_message.dart';
import 'package:mobile_assistant/shared/widgets/specimen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    await ref
        .read(chatNotifierProvider.notifier)
        .sendMessage(text, DateTime.now(), isUser: true);
    _scrollToBottom();
  }

  Future<void> _pickAndAttach() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => const SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetOption(
              icon: Icons.photo_library_outlined,
              label: 'Photo from gallery',
              value: 'gallery',
            ),
            _SheetOption(
              icon: Icons.document_scanner_outlined,
              label: 'Scan a document',
              value: 'ocr',
            ),
            _SheetOption(
              icon: Icons.insert_drive_file_outlined,
              label: 'PDF or text file',
              value: 'file',
            ),
            SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    final notifier = ref.read(chatNotifierProvider.notifier);

    if (action == 'file') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'md', 'csv'],
      );
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        String text = '';
        if (path.toLowerCase().endsWith('.pdf')) {
          final bytes = File(path).readAsBytesSync();
          final PdfDocument document = PdfDocument(inputBytes: bytes);
          text = PdfTextExtractor(document).extractText();
          document.dispose();
        } else {
          text = await File(path).readAsString();
        }
        if (mounted && text.isNotEmpty) {
          _inputCtrl.text = text;
        }
      }
    } else {
      final source = action == 'gallery'
          ? ImageSource.gallery
          : ImageSource.camera;
      final xfile = await _picker.pickImage(source: source, imageQuality: 85);
      if (xfile == null || !mounted) return;

      if (action == 'ocr') {
        final prompt = await notifier.processImageAttachment(xfile.path);
        if (prompt != null && mounted) {
          _inputCtrl.text = prompt;
        }
      } else {
        notifier.attachImage(xfile.path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatNotifierProvider);
    final voiceState = ref.watch(voiceNotifierProvider);

    // Auto-scroll when new messages arrive
    ref.listen(chatNotifierProvider, (prev, next) {
      if ((prev?.messages.length ?? 0) < next.messages.length) {
        _scrollToBottom();
      }
    });

    // Live STT streaming: sync partial transcript into the input field
    ref.listen(voiceNotifierProvider, (prev, next) {
      if (next.isListening && next.transcript.isNotEmpty && mounted) {
        _inputCtrl
          ..text = next.transcript
          ..selection = TextSelection.fromPosition(
            TextPosition(offset: next.transcript.length),
          );
      }
    });

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final waiting = state.pendingAction != null;
    return Scaffold(
      drawer: _SessionDrawer(state: state),
      appBar: _buildAppBar(context, state),
      body: Column(
        children: [
          if (state.modelError != null)
            _ErrorBanner(
              message: state.modelError!,
              onDismiss: () =>
                  ref.read(chatNotifierProvider.notifier).clearErrors(),
            ),

          // While a label waits for the user, the conversation steps back.
          Expanded(
            child: AnimatedOpacity(
              opacity: waiting ? 0.7 : 1,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              child: _buildMessageList(state),
            ),
          ),

          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => SizeTransition(
              sizeFactor: anim,
              axisAlignment: 1,
              child: FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
            ),
            child: waiting
                ? ConstrainedBox(
                    key: ObjectKey(state.pendingAction),
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: ActionConfirmationCard(
                        proposal: state.pendingAction!,
                        onConfirm: (p) => ref
                            .read(chatNotifierProvider.notifier)
                            .confirmAction(p),
                        onCancel: () => ref
                            .read(chatNotifierProvider.notifier)
                            .cancelAction(),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),

          // Input bar
          ChatInputBar(
            controller: _inputCtrl,
            isGenerating: state.isGenerating,
            hasAttachment: state.pendingAttachmentPath != null,
            onSend: _sendMessage,
            onAttach: _pickAndAttach,
            onRemoveAttachment: () =>
                ref.read(chatNotifierProvider.notifier).removeAttachment(),
            isListening: voiceState.isListening,
            onMic: () async {
              final err = await ref
                  .read(voiceNotifierProvider.notifier)
                  .startListening();
              if (err.isNotEmpty && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            onMicStop: () async {
              await ref.read(voiceNotifierProvider.notifier).stopListening();
              final transcript = ref
                  .read(voiceNotifierProvider.notifier)
                  .consumeTranscript();
              if (transcript.isNotEmpty) {
                _inputCtrl.text = transcript;
                _sendMessage();
              }
            },
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, ChatState state) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return AppBar(
      toolbarHeight: 64,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Conversations',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      titleSpacing: 4,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state.currentSession?.title ?? 'Chat',
            style: t.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              state.pendingAction != null
                  ? 'Waiting for you to check'
                  : state.isGenerating
                  ? 'Writing…'
                  : 'Kept on this phone',
              key: ValueKey('${state.isGenerating}${state.pendingAction}'),
              style: t.bodySmall!.copyWith(
                color: state.pendingAction != null
                    ? cs.onSurface
                    : cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_square),
          tooltip: 'New conversation',
          onPressed: () =>
              ref.read(chatNotifierProvider.notifier).createNewSession(),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          tooltip: 'More',
          onSelected: (v) async {
            if (v == 'clear') {
              ref.read(chatNotifierProvider.notifier).clearChat();
            } else if (v == 'delete' && state.currentSession?.id != null) {
              ref
                  .read(chatNotifierProvider.notifier)
                  .deleteSession(state.currentSession!.id!);
            }
          },
          itemBuilder: (_) => [
            _menuItem('clear', Icons.delete_sweep_outlined, 'Clear messages'),
            _menuItem(
              'delete',
              Icons.delete_forever_outlined,
              'Delete conversation',
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }

  Widget _buildMessageList(ChatState state) {
    if (state.messages.isEmpty && !state.isGenerating) {
      return _EmptyChatState(
        onSuggestion: (text) {
          _inputCtrl.text = text;
          _sendMessage();
        },
      );
    }

    // Build item list: messages + in-progress plan steps
    // Steps from the current turn sit between the user's last message and
    // the reply they led to, in the order they happened.
    final lastUser = state.messages.lastIndexWhere((m) => m.isUser);
    final items = <_ChatItem>[
      for (final msg in state.messages.take(lastUser + 1))
        _ChatItem.message(msg),
      for (final step in state.currentPlan) _ChatItem.step(step),
      for (final msg in state.messages.skip(lastUser + 1))
        _ChatItem.message(msg),
    ];
    if (state.isGenerating &&
        state.currentPlan.isEmpty &&
        state.pendingAction == null) {
      items.add(_ChatItem.typing());
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        if (item.message != null) {
          return MessageBubble(message: item.message!);
        }
        if (item.step != null) {
          return AgentActionCard(step: item.step!);
        }
        return const TypingIndicator();
      },
    );
  }
}

class _ChatItem {
  const _ChatItem._({this.message, this.step, this.isTyping = false});
  factory _ChatItem.message(ChatMessage m) => _ChatItem._(message: m);
  factory _ChatItem.step(AgentStep s) => _ChatItem._(step: s);
  factory _ChatItem.typing() => const _ChatItem._(isTyping: true);
  final ChatMessage? message;
  final AgentStep? step;
  final bool isTyping;
}

// ── Session Drawer ─────────────────────────────────────────────────────────

class _SessionDrawer extends ConsumerWidget {
  const _SessionDrawer({required this.state});
  final ChatState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return NavigationDrawer(
      selectedIndex: state.sessions.indexWhere(
        (s) => s.id == state.currentSession?.id,
      ),
      onDestinationSelected: (i) {
        ref
            .read(chatNotifierProvider.notifier)
            .switchSession(state.sessions[i]);
        Navigator.pop(context);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 16, 8),
          child: Row(
            children: [
              Expanded(child: Text('Conversations', style: t.titleMedium)),
              TextButton.icon(
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New'),
                onPressed: () {
                  ref.read(chatNotifierProvider.notifier).createNewSession();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
        if (state.sessions.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 16),
            child: Text(
              'Past conversations show up here.',
              style: t.bodyMedium,
            ),
          ),
        for (final session in state.sessions)
          NavigationDrawerDestination(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(
              Icons.chat_bubble_rounded,
              color: cs.onPrimaryContainer,
            ),
            label: SizedBox(
              width: 220,
              child: Text(
                session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Empty Chat State ───────────────────────────────────────────────────────

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState({required this.onSuggestion});
  final void Function(String) onSuggestion;

  static const _examples = <(ItemKind, String)>[
    (ItemKind.event, 'Dentist next Thursday at 4pm'),
    (ItemKind.task, 'Remind me to renew my passport by Friday'),
    (ItemKind.expense, 'I paid 1,200 for lunch today'),
    (ItemKind.memory, 'Remember that my locker code is 4417'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Say it the way you would to a friend.',
            style: t.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'I turn it into an event, task, expense or note, and nothing is '
            'saved until you check it.',
            style: t.bodyLarge!.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, e) in _examples.indexed) ...[
                if (i > 0) const Divider(indent: 56),
                ListTile(
                  leading: KindSwatch(kind: e.$1, size: 28),
                  title: Text(e.$2),
                  trailing: const Icon(Icons.north_west_rounded, size: 18),
                  onTap: () => onSuggestion(e.$2),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ── Error Banner ───────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.errorContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: cs.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  color: cs.onErrorContainer,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss',
              color: cs.onErrorContainer,
              icon: const Icon(Icons.close_rounded),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bottom Sheet Option Row ────────────────────────────────────────────────

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () => Navigator.pop(context, value),
    );
  }
}
