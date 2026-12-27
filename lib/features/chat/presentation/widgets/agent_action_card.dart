import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/shared/models/agent_step.dart';
import 'package:mobile_assistant/shared/widgets/specimen.dart';

/// A one-line row in the chat for each step the assistant takes: running,
/// filed, or failed.
class AgentActionCard extends StatelessWidget {
  const AgentActionCard({required this.step, super.key});
  final AgentStep step;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sp = Specimen.of(context);
    final t = Theme.of(context).textTheme;
    final kind = kindForAction(step.description);
    final done = step.isCompleted;
    final wrote =
        kind != ItemKind.note &&
        !RegExp(
          r'search|find|list|get|read|look',
        ).hasMatch(step.description.toLowerCase());
    final result = step.result;
    final failed =
        result != null &&
        (result.toLowerCase().contains('error') ||
            result.toLowerCase().contains('fail'));

    final Widget lead = !done
        ? SizedBox.square(
            dimension: 24,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.onSurfaceVariant,
              ),
            ),
          )
        : failed
        ? Icon(Icons.error_outline_rounded, color: sp.critical, size: 24)
        : KindSwatch(kind: kind);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: sp.label,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: failed ? sp.critical : cs.outlineVariant,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              lead,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.description,
                      style: t.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (result != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        result,
                        style: t.bodySmall!.copyWith(
                          color: failed ? sp.critical : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (done && !failed) ...[
                const SizedBox(width: 8),
                Text(
                  wrote ? 'FILED' : 'DONE',
                  style: AppTheme.typedKey(
                    context,
                  ).copyWith(color: wrote ? sp.stamp : null),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
