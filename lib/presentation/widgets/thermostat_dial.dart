import 'dart:math' as math;

import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import '../../domain/home.dart';
import 'looks.dart';

/// Draggable 270 degree temperature dial.
class ThermostatDial extends StatefulWidget {
  const ThermostatDial({
    super.key,
    required this.device,
    required this.unit,
    required this.onChanged,
  });

  final Device device;
  final TemperatureUnit unit;
  final ValueChanged<int> onChanged;

  @override
  State<ThermostatDial> createState() => _ThermostatDialState();
}

class _ThermostatDialState extends State<ThermostatDial> {
  static const _size = 264.0;
  int? _dragging;

  int _valueAt(Offset position) {
    final offset = position - const Offset(_size / 2, _size / 2);
    final angle =
        (math.atan2(offset.dy, offset.dx) - math.pi * 0.75) % (math.pi * 2);
    final ratio = angle > math.pi * 1.75
        ? 0.0
        : (angle / (math.pi * 1.5)).clamp(0.0, 1.0);
    return clampTarget((minTarget + ratio * (maxTarget - minTarget)).round());
  }

  void _commit() {
    final value = _dragging;
    if (value != null) widget.onChanged(value);
    setState(() => _dragging = null);
  }

  @override
  Widget build(BuildContext context) {
    final value = _dragging ?? widget.device.level;
    final measured = widget.device.measured;
    return GestureDetector(
      onTapUp: (d) => widget.onChanged(_valueAt(d.localPosition)),
      onPanUpdate: (d) => setState(() => _dragging = _valueAt(d.localPosition)),
      onPanEnd: (_) => _commit(),
      onPanCancel: () => setState(() => _dragging = null),
      child: SizedBox.square(
        dimension: _size,
        child: CustomPaint(
          painter: _DialPainter(
            ratio: (value - minTarget) / (maxTarget - minTarget),
            enabled: widget.device.isOn,
            tone: heatColor(value),
            track: context.colors.outlineVariant,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  switch (widget.device) {
                    Device(isOn: false) => 'Off',
                    Device(isHeating: true) => 'Heating to',
                    _ => 'Holding at',
                  },
                  style: context.text.titleSmall?.copyWith(
                    color: widget.device.isHeating
                        ? toneOf(context, const Color(0xFFB45309))
                        : context.colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  widget.unit.format(value),
                  style: context.text.displayLarge,
                ),
                if (measured != null)
                  Text(
                    'Room is ${widget.unit.format(measured, decimals: 1)}',
                    style: context.text.bodyMedium,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.ratio,
    required this.enabled,
    required this.tone,
    required this.track,
  });

  final double ratio;
  final bool enabled;
  final Color tone;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    final rect = (Offset.zero & size).deflate(18);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 20;
    canvas.drawArc(rect, start, sweep, false, paint..color = track);
    final active = enabled ? tone : track;
    canvas.drawArc(
      rect,
      start,
      math.max(0.01, sweep * ratio),
      false,
      paint..color = active,
    );
    final angle = start + sweep * ratio;
    final knob =
        rect.center +
        Offset(math.cos(angle), math.sin(angle)) * (rect.width / 2);
    canvas
      ..drawCircle(knob, 16, Paint()..color = Colors.white)
      ..drawCircle(knob, 8, Paint()..color = active);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.ratio != ratio || old.enabled != enabled || old.track != track;
}
