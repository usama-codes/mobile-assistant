import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';

/// Rounded-rectangle outline that is dashed while [solid] is 0 and closes
/// into a continuous line as [solid] reaches 1.
class LabelOutlinePainter extends CustomPainter {
  LabelOutlinePainter({
    required this.color,
    required this.solid,
    this.radius = AppTheme.radiusM,
    this.width = 1.5,
  });

  final Color color;
  final double solid;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final rect = (Offset.zero & size).deflate(width / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    if (solid >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    const dash = 6.0;
    final gap = 4.0 * (1 - solid);
    for (final ui.PathMetric m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        final end = (d + dash).clamp(0.0, m.length);
        canvas.drawPath(m.extractPath(d, end), paint);
        d = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(LabelOutlinePainter old) =>
      old.solid != solid || old.color != color;
}

/// Small rounded square in the kind's colour carrying its icon.
class KindSwatch extends StatelessWidget {
  const KindSwatch({required this.kind, this.size = 24, super.key});
  final ItemKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final sp = Specimen.of(context);
    final c = sp.kind(kind);
    final on = ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? Colors.white
        : const Color(0xFF15201A);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(size / 4),
      ),
      child: Icon(kind.icon, size: size * 0.62, color: on),
    );
  }
}

/// A typed key/value row inside a label. Keys are typewriter capitals;
/// values use the UI face. [trailing] sits right-aligned in tabular figures.
class LabelField extends StatelessWidget {
  const LabelField({
    required this.name,
    required this.child,
    this.trailing,
    super.key,
  });

  final String name;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 72,
            child: Text(name.toUpperCase(), style: AppTheme.typedKey(context)),
          ),
          Expanded(child: child),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            Text(
              trailing!,
              style: t.titleMedium!.copyWith(
                fontFeatures: AppTheme.tabular,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The red filing stamp a label receives once it is filed.
class FilingStamp extends StatelessWidget {
  const FilingStamp({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final red = Specimen.of(context).stamp;
    return Transform.rotate(
      angle: -0.035,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: red, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          text,
          style: AppTheme.typedKey(context).copyWith(color: red, height: 1.4),
        ),
      ),
    );
  }
}

/// Formats a date the way labels print it: "Thu 07 Jan · 16:00".
String labelDate(DateTime dt, {DateTime? end, bool withTime = true}) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int v) => v.toString().padLeft(2, '0');
  String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
  final l = dt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = DateTime(l.year, l.month, l.day).difference(today).inDays;
  final day = switch (diff) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => '${days[l.weekday - 1]} ${two(l.day)} ${months[l.month - 1]}',
  };
  if (!withTime) return day;
  final e = end?.toLocal();
  return e == null ? '$day · ${hm(l)}' : '$day · ${hm(l)}–${hm(e)}';
}
