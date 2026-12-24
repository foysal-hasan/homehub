import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../cubits/home_controller.dart';
import '../cubits/home_settings_cubit.dart';
import 'looks.dart';

/// Changes the home mode, warning about open doors before arming.
Future<void> changeMode(BuildContext context, HomeMode mode) async {
  final settings = context.read<HomeSettingsCubit>().state;
  final open = armingIssues(context.read<CollectionCubit<Device>>().items)
      .where((d) => !(settings.lockWhenArming && d.kind == DeviceKind.lock))
      .toList();
  if (mode.isArmed && !settings.mode.isArmed && open.isNotEmpty) {
    final confirmed = await context.confirm(
      title: 'Some doors are open',
      message:
          '${open.map((d) => d.name).join(', ')} '
          'will not be protected. Arm anyway?',
      action: 'Arm anyway',
    );
    if (!confirmed || !context.mounted) return;
  }
  HomeController.of(context).setMode(mode);
}

/// Hero of the home tab: house state at a glance and the mode switch.
class ModeCard extends StatelessWidget {
  const ModeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<HomeSettingsCubit>().state;
    final devices = context.watch<CollectionCubit<Device>>().items;
    final temperature = averageTemperature(devices);
    final lights = devices
        .where((d) => d.kind == DeviceKind.light && d.isOn && d.isOnline)
        .length;
    final (headline, color) = switch (settings.mode) {
      HomeMode.home => ('Everyone is home', const Color(0xFF0A6EA8)),
      HomeMode.away => ('Watching the house', const Color(0xFF0F766E)),
      HomeMode.night => ('Quiet for the night', const Color(0xFF2B3A86)),
    };
    return ArtTile(
      color: color,
      seed: settings.mode.index + 6,
      radius: 28,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(modeIcon(settings.mode), color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    headline,
                    style: context.text.titleLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _Reading(
                  temperature == null
                      ? '-'
                      : settings.unit.format(temperature, decimals: 1),
                  'Indoors',
                ),
                _Reading('$lights', lights == 1 ? 'Light on' : 'Lights on'),
                _Reading('${Fmt.number(totalWatts(devices))} W', 'Power now'),
              ],
            ),
            const SizedBox(height: 18),
            _ModeSwitch(selected: settings.mode),
          ],
        ),
      ),
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: context.text.headlineSmall?.copyWith(color: Colors.white),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          style: context.text.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.86),
          ),
        ),
      ],
    ),
  );
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.selected});

  final HomeMode selected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        for (final mode in HomeMode.values)
          Expanded(
            child: Material(
              color: mode == selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: ValueKey('mode_${mode.name}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => changeMode(context, mode),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Text(
                    mode.label,
                    textAlign: TextAlign.center,
                    style: context.text.labelLarge?.copyWith(
                      color: mode == selected
                          ? const Color(0xFF0B2A3C)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
