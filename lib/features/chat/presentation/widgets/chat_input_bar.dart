import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';

/// Bottom input: attach, text, and mic or send.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    required this.controller,
    required this.isGenerating,
    required this.hasAttachment,
    required this.onSend,
    required this.onAttach,
    required this.onRemoveAttachment,
    super.key,
    this.isListening = false,
    this.onMic,
    this.onMicStop,
  });
  final TextEditingController controller;
  final bool isGenerating;
  final bool hasAttachment;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onRemoveAttachment;
  final bool isListening;
  final VoidCallback? onMic;
  final VoidCallback? onMicStop;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChange);
  }

  void _onTextChange() {
    final has = widget.controller.text.trim().isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final Widget trailing;
    if (widget.isListening) {
      trailing = IconButton.filled(
        key: const ValueKey('stop'),
        tooltip: 'Stop and send',
        style: IconButton.styleFrom(
          backgroundColor: cs.tertiary,
          foregroundColor: cs.onTertiary,
        ),
        onPressed: widget.onMicStop,
        icon: const Icon(Icons.stop_rounded),
      );
    } else if (_hasText) {
      trailing = IconButton.filled(
        key: const ValueKey('send'),
        tooltip: 'Send',
        onPressed: widget.isGenerating ? null : widget.onSend,
        icon: widget.isGenerating
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.onSurfaceVariant,
                ),
              )
            : const Icon(Icons.arrow_upward_rounded),
      );
    } else {
      trailing = IconButton(
        key: const ValueKey('mic'),
        tooltip: 'Speak',
        onPressed: widget.isGenerating ? null : widget.onMic,
        icon: const Icon(Icons.mic_none_rounded),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.hasAttachment)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: InputChip(
                  avatar: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Image attached'),
                  onDeleted: widget.onRemoveAttachment,
                  deleteButtonTooltipMessage: 'Remove image',
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusXL),
              border: Border.all(
                color: widget.isListening ? cs.tertiary : cs.outlineVariant,
                width: widget.isListening ? 2 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach a photo or file',
                    onPressed: widget.isGenerating ? null : widget.onAttach,
                    icon: const Icon(Icons.add_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      enabled: !widget.isGenerating,
                      maxLines: 5,
                      minLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      style: t.bodyLarge,
                      decoration: InputDecoration(
                        hintText: widget.isListening
                            ? 'Listening…'
                            : 'Ask or tell me something',
                        hintMaxLines: 1,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 12,
                        ),
                        isDense: true,
                      ),
                      onSubmitted: (_) {
                        if (!widget.isGenerating && _hasText) widget.onSend();
                      },
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: trailing,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
