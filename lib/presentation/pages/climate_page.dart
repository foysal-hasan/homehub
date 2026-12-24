import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../cubits/home_controller.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/device_tile.dart';
import '../widgets/heating_timeline.dart';
import '../widgets/looks.dart';
import '../widgets/thermostat_dial.dart';
import 'device_form.dart';
import 'device_page.dart';
import 'heating_page.dart';

class ClimatePage extends StatefulWidget {
  const ClimatePage({super.key});

  @override
  State<ClimatePage> createState() => _ClimatePageState();
}

class _ClimatePageState extends State<ClimatePage> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    return Scaffold(
      appBar: AppBar(title: const Text('Climate')),
      body: CollectionView<Device>(
        builder: (context, all) {
          final zones = all
              .where((d) => d.kind == DeviceKind.thermostat)
              .toList();
          if (zones.isEmpty) {
            return EmptyState(
              icon: Icons.thermostat_rounded,
              title: 'No thermostats',
              message: 'Connect one to set targets and heating periods.',
              actionLabel: 'Add device',
              onAction: () => context.push<void>(const DeviceFormPage()),
            );
          }
          final zone = zones.firstWhere(
            (d) => d.id == _selectedId,
            orElse: () => zones.first,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              ChoiceChips<Device>(
                values: zones,
                selected: zone,
                labelOf: (d) => d.name,
                onSelected: (d) => setState(() => _selectedId = d.id),
              ),
              const SizedBox(height: 20),
              Center(
                child: ThermostatDial(
                  device: zone,
                  unit: unit,
                  onChanged: (v) => HomeController.of(
                    context,
                  ).setDevice(zone.copyWith(level: clampTarget(v), isOn: true)),
                ),
              ),
              _DialButtons(zone: zone),
              _TodayCard(zone: zone, unit: unit),
              const SectionHeader('All zones'),
              for (final other in zones)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ZoneRow(zone: other, unit: unit),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DialButtons extends StatelessWidget {
  const _DialButtons({required this.zone});

  final Device zone;

  @override
  Widget build(BuildContext context) {
    void setTarget(int v) => HomeController.of(
      context,
    ).setDevice(zone.copyWith(level: clampTarget(v), isOn: true));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 20,
      children: [
        IconButton.filledTonal(
          tooltip: 'Cooler',
          iconSize: 28,
          onPressed: zone.isOnline && zone.level > minTarget
              ? () => setTarget(zone.level - 1)
              : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        IconButton.filled(
          tooltip: zone.isOn ? 'Turn off' : 'Turn on',
          iconSize: 28,
          onPressed: zone.isOnline
              ? () => toggleDevice(context, zone, isOn: !zone.isOn)
              : null,
          icon: const Icon(Icons.power_settings_new_rounded),
        ),
        IconButton.filledTonal(
          tooltip: 'Warmer',
          iconSize: 28,
          onPressed: zone.isOnline && zone.level < maxTarget
              ? () => setTarget(zone.level + 1)
              : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.zone, required this.unit});

  final Device zone;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final blocks = context
        .watch<CollectionCubit<HeatingBlock>>()
        .items
        .where((b) => b.deviceId == zone.id && b.days.contains(now.weekday))
        .toList();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: AppCard(
        onTap: () => context.push<void>(HeatingPage(deviceId: zone.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Today's heating",
                    style: context.text.titleMedium,
                  ),
                ),
                Text(
                  'Edit',
                  style: context.text.labelLarge?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            HeatingTimeline(blocks: blocks, unit: unit, now: now),
          ],
        ),
      ),
    );
  }
}

class _ZoneRow extends StatelessWidget {
  const _ZoneRow({required this.zone, required this.unit});

  final Device zone;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final measured = zone.measured;
    final tone = zone.isHeating ? const Color(0xFFB45309) : null;
    return AppCard(
      onTap: () => context.push<void>(DevicePage(id: zone.id)),
      child: Row(
        children: [
          IconBadge(Icons.thermostat_rounded, color: tone),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(zone.name, style: context.text.titleSmall),
                Text(
                  zone.status,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            measured == null ? '-' : unit.format(measured, decimals: 1),
            style: context.text.titleLarge,
          ),
        ],
      ),
    );
  }
}
