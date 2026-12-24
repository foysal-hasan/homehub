import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import 'looks.dart';

/// One day of heating periods on a 24-hour bar.
class HeatingTimeline extends StatelessWidget {
  const HeatingTimeline({
    super.key,
    required this.blocks,
    required this.unit,
    this.now,
    this.showsHours = true,
  });

  final List<HeatingBlock> blocks;
  final TemperatureUnit unit;

  /// Draws a marker at this time.
  final DateTime? now;
  final bool showsHours;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      LayoutBuilder(
        builder: (context, constraints) {
          double x(int minute) => constraints.maxWidth * minute / 1440;
          final time = now;
          return SizedBox(
            height: 36,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.colors.outlineVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                for (final block in blocks)
                  Positioned(
                    left: x(block.start),
                    width: x(block.end - block.start) - 1,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: heatColor(block.target),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            unit.format(block.target),
                            style: context.text.labelMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (time != null)
                  Positioned(
                    left: x(time.hour * 60 + time.minute) - 1.5,
                    top: -4,
                    bottom: -4,
                    width: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.colors.onSurface,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      if (showsHours) ...[
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final hour in const ['00', '06', '12', '18', '24'])
              Text(
                hour,
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ],
    ],
  );
}
