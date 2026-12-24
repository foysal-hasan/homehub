import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/day_picker.dart';
import '../widgets/heating_timeline.dart';
import '../widgets/looks.dart';

/// Weekly heating plan of one thermostat.
class HeatingPage extends StatelessWidget {
  const HeatingPage({super.key, required this.deviceId});

  final String deviceId;

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  void _edit(BuildContext context, [HeatingBlock? block]) =>
      context.sheet<void>((_) => _BlockForm(deviceId: deviceId, block: block));

  @override
  Widget build(BuildContext context) {
    final device = context.watch<CollectionCubit<Device>>().byId(deviceId);
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    final cubit = context.watch<CollectionCubit<HeatingBlock>>();
    final blocks = cubit.items.where((b) => b.deviceId == deviceId).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(device?.name ?? 'Heating')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add period'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Text(
            'The target changes when a period starts. You can still adjust it '
            'by hand at any time.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              spacing: 10,
              children: [
                for (var day = 1; day <= 7; day++)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 44,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _names[day - 1],
                            style: context.text.labelLarge?.copyWith(
                              color: day == today.weekday
                                  ? context.colors.primary
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: HeatingTimeline(
                          blocks: blocks
                              .where((b) => b.days.contains(day))
                              .toList(),
                          unit: unit,
                          now: day == today.weekday ? today : null,
                          showsHours: day == 7,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SectionHeader('Heating periods'),
          if (blocks.isEmpty)
            Text(
              'No periods yet. The thermostat keeps its last target.',
              style: context.text.bodyMedium,
            ),
          for (final block in blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                onTap: () => _edit(context, block),
                child: Row(
                  children: [
                    IconBadge(
                      Icons.local_fire_department_rounded,
                      color: heatColor(block.target),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${formatMinute(block.start)} to '
                            '${formatMinute(block.end)}',
                            style: context.text.titleSmall,
                          ),
                          Text(
                            '${describeDays(block.days)}, '
                            '${unit.format(block.target)}',
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete period',
                      onPressed: () {
                        cubit.remove(block.id);
                        context.showUndo(
                          'Heating period deleted',
                          () => cubit.add(block),
                        );
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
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

class _BlockForm extends StatefulWidget {
  const _BlockForm({required this.deviceId, this.block});

  final String deviceId;
  final HeatingBlock? block;

  @override
  State<_BlockForm> createState() => _BlockFormState();
}

class _BlockFormState extends State<_BlockForm> {
  late Set<int> _days = widget.block?.days ?? {1, 2, 3, 4, 5};
  late int _start = widget.block?.start ?? 390;
  late int _end = widget.block?.end ?? 510;
  late int _target = widget.block?.target ?? 21;

  HeatingBlock get _draft => HeatingBlock(
    id: widget.block?.id ?? 'draft',
    deviceId: widget.deviceId,
    days: _days,
    start: _start,
    end: _end,
    target: _target,
  );

  void _save() {
    final cubit = context.read<CollectionCubit<HeatingBlock>>();
    if (widget.block == null) {
      cubit.add(
        HeatingBlock(
          id: newId(),
          deviceId: widget.deviceId,
          days: _days,
          start: _start,
          end: _end,
          target: _target,
        ),
      );
    } else {
      cubit.update(_draft);
    }
    context.pop<void>();
  }

  @override
  Widget build(BuildContext context) {
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    final error = blockError(
      _draft,
      context.watch<CollectionCubit<HeatingBlock>>().items,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Text(
          widget.block == null ? 'New heating period' : 'Edit heating period',
          style: context.text.titleLarge,
        ),
        DayPicker(
          selected: _days,
          onChanged: (days) => setState(() => _days = days),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final minute = await pickMinute(context, _start);
                  if (minute != null) setState(() => _start = minute);
                },
                child: Text('From ${formatMinute(_start)}'),
              ),
            ),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final minute = await pickMinute(context, _end);
                  if (minute == null) return;
                  // Midnight as an end means the end of the day.
                  setState(() => _end = minute == 0 ? 1440 : minute);
                },
                child: Text('To ${formatMinute(_end)}'),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _target.toDouble(),
                min: minTarget.toDouble(),
                max: maxTarget.toDouble(),
                divisions: maxTarget - minTarget,
                onChanged: (v) => setState(() => _target = v.round()),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(
                unit.format(_target),
                textAlign: TextAlign.end,
                style: context.text.titleLarge,
              ),
            ),
          ],
        ),
        if (error != null)
          Text(
            error,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.error,
            ),
          ),
        FilledButton(
          onPressed: error == null ? _save : null,
          child: const Text('Save period'),
        ),
      ],
    );
  }
}
