import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/tasks/presentation/tasks_provider.dart';
import 'package:mobile_assistant/shared/models/priority.dart';
import 'package:mobile_assistant/shared/models/task_item.dart';
import 'package:mobile_assistant/shared/widgets/empty_state.dart';
import 'package:mobile_assistant/shared/widgets/skeleton_loader.dart';

const List<(String?, String)> _repeatOptions = [
  (null, 'Never'),
  ('FREQ=DAILY', 'Daily'),
  ('FREQ=WEEKLY', 'Weekly'),
  ('FREQ=MONTHLY', 'Monthly'),
];

String _priorityLabel(Priority p) => switch (p) {
  Priority.low => 'Low',
  Priority.medium => 'Normal',
  Priority.high => 'High',
  Priority.critical => 'Urgent',
};

// ─────────────────────────────────────────────────────────────────────────────

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tasksNotifierProvider);
    final open = async.value?.where((t) => !t.completed).length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tasks'),
            if (open != null)
              Text(
                open == 0 ? 'All done' : '$open open',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: async.when(
        loading: () => ListView.builder(
          itemCount: 5,
          itemBuilder: (_, _) => const TaskRowSkeleton(),
        ),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Tasks could not be loaded',
          subtitle: '$e',
        ),
        data: (tasks) => tasks.isEmpty
            ? EmptyState(
                icon: Icons.check_box_outlined,
                title: 'No tasks yet',
                subtitle:
                    'Add one here, or tell the assistant something like '
                    '"remind me to call the bank tomorrow".',
                actionLabel: 'New task',
                onAction: () => _showTaskSheet(context, ref, null),
              )
            : _TaskList(tasks: tasks),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTaskSheet(context, ref, null),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TaskList extends StatelessWidget {
  const _TaskList({required this.tasks});
  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final weekEnd = todayEnd.add(const Duration(days: 6));

    final open = tasks.where((t) => !t.completed).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final done = tasks.where((t) => t.completed).toList();

    final groups = <(String, List<TaskItem>)>[
      ('Overdue', open.where((t) => t.dueDate.isBefore(now)).toList()),
      (
        'Today',
        open
            .where(
              (t) => !t.dueDate.isBefore(now) && !t.dueDate.isAfter(todayEnd),
            )
            .toList(),
      ),
      (
        'This week',
        open
            .where(
              (t) => t.dueDate.isAfter(todayEnd) && !t.dueDate.isAfter(weekEnd),
            )
            .toList(),
      ),
      ('Later', open.where((t) => t.dueDate.isAfter(weekEnd)).toList()),
      ('Done', done),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
      children: [
        for (final (label, items) in groups)
          if (items.isNotEmpty) ...[
            _GroupHeader(label: label, count: items.length),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, t) in items.indexed) ...[
                    if (i > 0) const Divider(indent: 52),
                    _TaskRow(key: ValueKey(t.id ?? t.title), task: t),
                  ],
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.typedKey(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: label == 'Overdue'
                ? style.copyWith(color: Specimen.of(context).critical)
                : style,
          ),
          const Spacer(),
          Text('$count', style: style.copyWith(fontFeatures: AppTheme.tabular)),
        ],
      ),
    );
  }
}

/// Square mark: hollow while open, filled with a check once done.
class _Mark extends StatelessWidget {
  const _Mark({required this.done, required this.onTap, required this.label});
  final bool done;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      checked: done,
      label: label,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: AnimatedContainer(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: done ? ink : Colors.transparent,
                border: Border.all(color: ink, width: 1.5),
                borderRadius: BorderRadius.circular(3),
              ),
              child: done
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.surface,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({required this.task, super.key});
  final TaskItem task;

  String _due(DateTime d) {
    final now = DateTime.now();
    final sameDay =
        d.year == now.year && d.month == now.month && d.day == now.day;
    if (sameDay) return DateFormat('HH:mm').format(d);
    if (d.year == now.year) return DateFormat('d MMM').format(d);
    return DateFormat('d MMM yy').format(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sp = Specimen.of(context);
    final overdue = !task.completed && task.dueDate.isBefore(DateTime.now());
    final flagged =
        task.priority == Priority.high || task.priority == Priority.critical;

    final meta = <String>[
      if (task.description.isNotEmpty) task.description.split('\n').first,
      if (task.isRecurring) task.recurrenceLabel,
    ];

    return Dismissible(
      key: ValueKey('dismiss-${task.id ?? task.title}'),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: cs.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 24),
            child: Icon(
              Icons.delete_outline_rounded,
              color: cs.onErrorContainer,
            ),
          ),
        ),
      ),
      onDismissed: (_) {
        if (task.id == null) return;
        final notifier = ref.read(tasksNotifierProvider.notifier);
        notifier.deleteTask(task.id!);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Deleted "${task.title}"'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => notifier.createTask(
                  title: task.title,
                  description: task.description,
                  dueDate: task.dueDate,
                  completed: task.completed,
                  priority: task.priority,
                  recurrenceRule: task.recurrenceRule,
                ),
              ),
            ),
          );
      },
      child: InkWell(
        onTap: () => _showTaskSheet(context, ref, task),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Row(
            children: [
              _Mark(
                done: task.completed,
                label: task.completed ? 'Mark as not done' : 'Mark as done',
                onTap: () =>
                    ref.read(tasksNotifierProvider.notifier).toggleTask(task),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: t.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: task.completed
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.completed ? cs.onSurfaceVariant : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (meta.isNotEmpty)
                        Text(
                          meta.join(' · '),
                          style: t.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _due(task.dueDate),
                    style: t.labelLarge!.copyWith(
                      fontFeatures: AppTheme.tabular,
                      color: overdue
                          ? sp.critical
                          : task.completed
                          ? cs.onSurfaceVariant
                          : null,
                    ),
                  ),
                  if (flagged && !task.completed)
                    Text(
                      _priorityLabel(task.priority).toUpperCase(),
                      style: AppTheme.typedKey(context).copyWith(
                        color: AppTheme.priorityColor(context, task.priority),
                        height: 1.4,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add / edit sheet
// ─────────────────────────────────────────────────────────────────────────────

Future<void> _showTaskSheet(
  BuildContext context,
  WidgetRef ref,
  TaskItem? existing,
) async {
  final titleCtrl = TextEditingController(text: existing?.title);
  final descCtrl = TextEditingController(text: existing?.description);
  var dueDate =
      existing?.dueDate ??
      DateTime.now()
          .add(const Duration(hours: 1))
          .copyWith(second: 0, millisecond: 0);
  var priority = existing?.priority ?? Priority.medium;
  var recurrenceRule = existing?.recurrenceRule;
  String? titleError;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        final t = Theme.of(ctx).textTheme;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'New task' : 'Edit task',
                style: t.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                autofocus: existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'What needs doing',
                  errorText: titleError,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 24),
              Text('DUE', style: AppTheme.typedKey(ctx)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  minimumSize: const Size.fromHeight(52),
                  alignment: AlignmentDirectional.centerStart,
                ),
                icon: const Icon(Icons.schedule_outlined),
                label: Text(
                  DateFormat('EEE d MMM · HH:mm').format(dueDate),
                  style: t.bodyLarge!.copyWith(fontFeatures: AppTheme.tabular),
                ),
                onPressed: () async {
                  final now = DateTime.now();
                  final date = await showDatePicker(
                    context: ctx,
                    initialDate: dueDate.isBefore(now) ? now : dueDate,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365 * 5)),
                  );
                  if (date == null || !ctx.mounted) return;
                  final time = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.fromDateTime(dueDate),
                  );
                  final next = DateTime(
                    date.year,
                    date.month,
                    date.day,
                    time?.hour ?? dueDate.hour,
                    time?.minute ?? dueDate.minute,
                  );
                  if (next.isBefore(DateTime.now())) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Pick a time later than now.'),
                        ),
                      );
                    }
                    return;
                  }
                  setSt(() => dueDate = next);
                },
              ),
              const SizedBox(height: 24),
              Text('PRIORITY', style: AppTheme.typedKey(ctx)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<Priority>(
                  showSelectedIcon: false,
                  segments: [
                    for (final p in Priority.values)
                      ButtonSegment(value: p, label: Text(_priorityLabel(p))),
                  ],
                  selected: {priority},
                  onSelectionChanged: (s) => setSt(() => priority = s.first),
                ),
              ),
              const SizedBox(height: 24),
              Text('REPEAT', style: AppTheme.typedKey(ctx)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (rule, label) in _repeatOptions)
                      ButtonSegment(value: rule ?? '', label: Text(label)),
                  ],
                  selected: {recurrenceRule ?? ''},
                  onSelectionChanged: (s) => setSt(
                    () => recurrenceRule = s.first.isEmpty ? null : s.first,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  if (existing != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(ctx).colorScheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (existing.id != null) {
                          ref
                              .read(tasksNotifierProvider.notifier)
                              .deleteTask(existing.id!);
                        }
                      },
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) {
                        setSt(() => titleError = 'Give the task a name');
                        return;
                      }
                      Navigator.pop(ctx);
                      final n = ref.read(tasksNotifierProvider.notifier);
                      if (existing == null) {
                        await n.createTask(
                          title: title,
                          description: descCtrl.text.trim(),
                          dueDate: dueDate,
                          completed: false,
                          priority: priority,
                          recurrenceRule: recurrenceRule,
                        );
                      } else {
                        await n.updateTask(
                          existing.id!,
                          title,
                          descCtrl.text.trim(),
                          dueDate,
                          existing.completed,
                          priority,
                          recurrenceRule: recurrenceRule,
                        );
                      }
                    },
                    child: Text(existing == null ? 'Add task' : 'Save'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

extension on DateTime {
  DateTime copyWith({int? second, int? millisecond}) =>
      DateTime(year, month, day, hour, minute, second ?? 0, millisecond ?? 0);
}
