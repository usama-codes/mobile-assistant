import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/shared/models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({required this.message, super.key});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    return message.isUser
        ? _UserBubble(message: message)
        : _AssistantText(message: message);
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 56,
          end: 16,
          top: 8,
          bottom: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.attachmentPath != null &&
                File(message.attachmentPath!).existsSync())
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  child: Image.file(
                    File(message.attachmentPath!),
                    width: 184,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(AppTheme.radiusL),
                  topEnd: Radius.circular(AppTheme.radiusL),
                  bottomStart: Radius.circular(AppTheme.radiusL),
                  bottomEnd: Radius.circular(4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: SelectableText(
                  message.content,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssistantText extends StatelessWidget {
  const _AssistantText({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: 16,
        end: 40,
        top: 8,
        bottom: 8,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SelectableText(
          message.content,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// Shown while the assistant is writing.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label: 'Assistant is writing',
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 16,
          top: 12,
          bottom: 12,
        ),
        child: Row(
          children: List.generate(3, (i) {
            return AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final phase = (_ctrl.value - i * 0.18) % 1.0;
                final a =
                    0.25 + 0.75 * (phase < 0.5 ? phase * 2 : 2 - phase * 2);
                return Container(
                  margin: const EdgeInsetsDirectional.only(end: 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: a),
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              },
            );
          }),
        ),
      ),
    );
  }
}
