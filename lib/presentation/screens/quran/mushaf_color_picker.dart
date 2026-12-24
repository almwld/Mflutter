import 'dart:math' as math;

import 'package:flutter/material.dart';

/// HSV color wheel used for independent Mushaf ink and paper selection.
class MushafColorPickerDialog extends StatefulWidget {
  const MushafColorPickerDialog({
    super.key,
    required this.title,
    required this.initialColor,
  });

  final String title;
  final Color initialColor;

  @override
  State<MushafColorPickerDialog> createState() => _MushafColorPickerDialogState();
}

class _MushafColorPickerDialogState extends State<MushafColorPickerDialog> {
  late HSVColor _selected;

  @override
  void initState() {
    super.initState();
    _selected = HSVColor.fromColor(widget.initialColor);
  }

  void _selectAt(Offset point, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = point - center;
    final radius = math.min(size.width, size.height) / 2;
    final distance = math.min(delta.distance / radius, 1.0);
    if (distance < .08) return;
    final hue = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
    setState(() => _selected = HSVColor.fromAHSV(1, hue, distance, _selected.value));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFFFFEFC),
      title: Text(widget.title, textAlign: TextAlign.end,
        style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  return GestureDetector(
                    onPanDown: (details) => _selectAt(details.localPosition, size),
                    onPanUpdate: (details) => _selectAt(details.localPosition, size),
                    child: CustomPaint(
                      painter: _DottedColorWheelPainter(selected: _selected),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('داكن'),
                Expanded(
                  child: Slider(
                    value: _selected.value,
                    min: .15,
                    max: 1,
                    onChanged: (value) => setState(() => _selected = _selected.withValue(value)),
                    activeColor: _selected.toColor(),
                  ),
                ),
                const Text('فاتح'),
              ],
            ),
            Container(
              height: 42,
              decoration: BoxDecoration(
                color: _selected.toColor(),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black12),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF6421B8)),
          onPressed: () => Navigator.pop(context, _selected.toColor()),
          child: const Text('تطبيق اللون'),
        ),
      ],
    );
  }
}

class _DottedColorWheelPainter extends CustomPainter {
  const _DottedColorWheelPainter({required this.selected});
  final HSVColor selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * .46;
    final dotPaint = Paint()..style = PaintingStyle.fill;

    // Concentric dotted samples reproduce the reference palette while remaining
    // resolution-independent and responsive to touch.
    for (var ring = 1; ring <= 13; ring++) {
      final saturation = ring / 13;
      final count = 18 + ring * 5;
      for (var index = 0; index < count; index++) {
        final hue = index * 360 / count;
        final angle = hue * math.pi / 180;
        final point = center + Offset(math.cos(angle), math.sin(angle)) * (radius * saturation);
        dotPaint.color = HSVColor.fromAHSV(1, hue, saturation, selected.value).toColor();
        canvas.drawCircle(point, math.max(2.2, size.width * .014), dotPaint);
      }
    }

    canvas.drawCircle(center, radius * .085, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius * .085,
      Paint()..color = Colors.black12..style = PaintingStyle.stroke..strokeWidth = 1.5);

    final angle = selected.hue * math.pi / 180;
    final marker = center + Offset(math.cos(angle), math.sin(angle)) * (radius * selected.saturation);
    canvas.drawCircle(marker, size.width * .025, Paint()..color = Colors.white);
    canvas.drawCircle(marker, size.width * .025,
      Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant _DottedColorWheelPainter oldDelegate) =>
      oldDelegate.selected != selected;
}
