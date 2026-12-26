import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/shared/models/action_proposal.dart';
import 'package:mobile_assistant/shared/widgets/specimen.dart';

/// The proposal a request turns into, shown as a specimen label the user
/// checks before anything is written. Dashed while waiting; on confirm the
/// outline closes, the filing stamp lands, and the label is handed upstream.
class ActionConfirmationCard extends StatefulWidget {
  const ActionConfirmationCard({
    super.key,
    required this.proposal,
    required this.onConfirm,
    required this.onCancel,
  });

  final ActionProposal proposal;
  final void Function(ActionProposal confirmed) onConfirm;
  final VoidCallback onCancel;

  @override
  State<ActionConfirmationCard> createState() => _ActionConfirmationCardState();
}

class _ActionConfirmationCardState extends State<ActionConfirmationCard>
    with SingleTickerProviderStateMixin {
  late bool _isEditing;
  late ActionProposal _proposal;
  late final AnimationController _file;
  String? _stamp;

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;

  @override
  void initState() {
    super.initState();
    _isEditing = false;
    _proposal = widget.proposal;
    _file = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _titleController = TextEditingController(text: _proposal.title);
    _descriptionController = TextEditingController(
      text: _proposal.description ?? '',
    );
    _locationController = TextEditingController(text: _proposal.location ?? '');
  }

  @override
  void dispose() {
    _file.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _applyEdits() {
    _proposal = _proposal.copyWith(
      title: _titleController.text.trim().isEmpty
          ? _proposal.title
          : _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      clearDescription: _descriptionController.text.trim().isEmpty,
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      clearLocation: _locationController.text.trim().isEmpty,
    );
    setState(() => _isEditing = false);
  }

  Future<void> _confirm() async {
    if (_isEditing) _applyEdits();
    final now = TimeOfDay.now();
    String two(int v) => v.toString().padLeft(2, '0');
    setState(() => _stamp = 'FILED ${two(now.hour)}:${two(now.minute)}');
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _file.forward();
    }
    if (mounted) widget.onConfirm(_proposal);
  }

  ItemKind get _kind => kindForAction(_proposal.action);

  String get _confirmLabel => switch (_kind) {
    ItemKind.event => 'Add to calendar',
    ItemKind.task => 'Add task',
    ItemKind.expense => 'Log expense',
    ItemKind.memory => 'Remember',
    ItemKind.document => 'Save',
    ItemKind.note => 'Confirm',
  };

  String? get _amount {
    final a = _proposal.rawParams['amount'];
    if (a is! num) return null;
    final whole = a.round() == a;
    final s = whole ? a.toInt().toString() : a.toStringAsFixed(2);
    final grouped = s.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sp = Specimen.of(context);
    final t = theme.textTheme;
    final filed = _stamp != null;
    final p = _proposal;

    final header = Row(
      children: [
        KindSwatch(kind: _kind),
        const SizedBox(width: 8),
        Text(
          _kind.label.toUpperCase(),
          style: AppTheme.typedKey(context).copyWith(color: cs.onSurface),
        ),
        const Spacer(),
        if (filed)
          AnimatedBuilder(
            animation: _file,
            builder: (_, child) {
              final v = Curves.easeOutBack.transform(
                (_file.value / 0.55).clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: (_file.value / 0.3).clamp(0.0, 1.0),
                child: Transform.scale(scale: 1.35 - 0.35 * v, child: child),
              );
            },
            child: FilingStamp(text: _stamp!),
          )
        else
          Text(
            p.isConfident ? 'NOT FILED' : 'PLEASE CHECK',
            style: AppTheme.typedKey(
              context,
            ).copyWith(color: p.isConfident ? null : sp.warning),
          ),
      ],
    );

    final fields = <Widget>[
      LabelField(
        name: 'What',
        trailing: p.isExpense && !_isEditing ? _amount : null,
        child: _isEditing
            ? _EditField(controller: _titleController)
            : Text(p.title, style: t.titleMedium),
      ),
      if (p.startDate != null || p.isCalendarEvent || _isEditing)
        LabelField(
          name: 'When',
          child: _isEditing
              ? _DateButton(
                  date: p.startDate,
                  onPicked: (d) => setState(() {
                    final len = (p.startDate != null && p.endDate != null)
                        ? p.endDate!.difference(p.startDate!)
                        : const Duration(hours: 1);
                    p.startDate = d;
                    if (p.isCalendarEvent) p.endDate = d.add(len);
                  }),
                )
              : Text(
                  p.startDate == null
                      ? 'No date'
                      : labelDate(
                          p.startDate!,
                          end: p.isCalendarEvent ? p.endDate : null,
                          // Expenses are dated, not timed.
                          withTime: !p.isExpense,
                        ),
                  style: t.bodyLarge!.copyWith(fontFeatures: AppTheme.tabular),
                ),
        ),
      if (p.isCalendarEvent && (p.location != null || _isEditing))
        LabelField(
          name: 'Where',
          child: _isEditing
              ? _EditField(controller: _locationController, hint: 'Optional')
              : Text(p.location!, style: t.bodyLarge),
        ),
      if (p.description != null || _isEditing)
        LabelField(
          name: 'Note',
          child: _isEditing
              ? _EditField(
                  controller: _descriptionController,
                  hint: 'Optional',
                  maxLines: 3,
                )
              : Text(
                  p.description!,
                  style: t.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      if (p.sourceDocTitle != null)
        LabelField(
          name: 'From',
          child: Text(
            p.sourceDocTitle!,
            style: t.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];

    final actions = SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          TextButton(
            onPressed: filed ? null : widget.onCancel,
            style: TextButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
            child: const Text('Discard'),
          ),
          OutlinedButton(
            onPressed: filed
                ? null
                : (_isEditing
                      ? _applyEdits
                      : () => setState(() => _isEditing = true)),
            child: Text(_isEditing ? 'Done' : 'Edit'),
          ),
          FilledButton(
            onPressed: filed ? () {} : _confirm,
            child: Text(_confirmLabel),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: '${_kind.label} waiting for confirmation',
      child: AnimatedBuilder(
        animation: _file,
        builder: (context, child) => CustomPaint(
          foregroundPainter: LabelOutlinePainter(
            color: Color.lerp(
              sp.pending,
              cs.onSurface,
              filed ? Curves.easeOut.transform(_file.value) : 0,
            )!,
            solid: filed
                ? Curves.easeOutCubic.transform(
                    (_file.value / 0.45).clamp(0.0, 1.0),
                  )
                : 0,
          ),
          child: child,
        ),
        child: Material(
          color: sp.label,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: header,
                ),
                const SizedBox(height: 8),
                Divider(color: cs.outlineVariant),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: fields,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({required this.controller, this.hint, this.maxLines = 1});

  final TextEditingController controller;
  final String? hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: 1,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({required this.date, required this.onPicked});
  final DateTime? date;
  final ValueChanged<DateTime> onPicked;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusS),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: const Icon(Icons.edit_calendar_outlined, size: 18),
        label: Text(date != null ? labelDate(date!) : 'Pick a date'),
        onPressed: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: date ?? now,
            firstDate: now.subtract(const Duration(days: 365)),
            lastDate: now.add(const Duration(days: 365 * 5)),
          );
          if (picked == null || !context.mounted) return;
          final time = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(date ?? now),
          );
          onPicked(
            DateTime(
              picked.year,
              picked.month,
              picked.day,
              time?.hour ?? (date?.hour ?? 9),
              time?.minute ?? 0,
            ),
          );
        },
      ),
    );
  }
}
