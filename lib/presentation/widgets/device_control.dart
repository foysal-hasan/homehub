import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../cubits/home_controller.dart';
import '../cubits/home_settings_cubit.dart';
import '../pages/heating_page.dart';
import 'code_pad.dart';
import 'device_tile.dart';
import 'looks.dart';
import 'thermostat_dial.dart';

/// Main control of the device page, chosen by device kind and state.
class DeviceControl extends StatelessWidget {
  const DeviceControl({super.key, required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    if (!device.isOnline) return const _OfflinePanel();
    if (device.kind.isSensor) return _SensorPanel(device: device);
    if (device.kind == DeviceKind.thermostat) {
      final controller = HomeController.of(context);
      return Column(
        children: [
          ThermostatDial(
            device: device,
            unit: context.select((HomeSettingsCubit c) => c.state.unit),
            onChanged: (v) =>
                controller.setDevice(device.copyWith(level: v, isOn: true)),
          ),
          const SizedBox(height: 8),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      toggleDevice(context, device, isOn: !device.isOn),
                  icon: const Icon(Icons.power_settings_new_rounded),
                  label: Text(device.isOn ? 'Turn off' : 'Turn on'),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      context.push<void>(HeatingPage(deviceId: device.id)),
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Schedule'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return _SwitchPanel(device: device);
  }
}

class _SwitchPanel extends StatelessWidget {
  const _SwitchPanel({required this.device});

  final Device device;

  Future<void> _useCode(BuildContext context) async {
    final code = await context.sheet<String>(
      (_) => CodePad(title: device.name),
    );
    if (code == null || !context.mounted) return;
    final message = HomeController.of(
      context,
    ).enterCode(device, code, context.read<CollectionCubit<Member>>().items);
    context.toast(message);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final isLock = device.kind == DeviceKind.lock;
    final fill = device.isOn ? device.level / 100 : 0.0;
    return Column(
      children: [
        Semantics(
          button: true,
          label: '${device.name}, ${device.status}',
          child: Material(
            color: scheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(44),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: InkWell(
              onTap: () => toggleDevice(context, device, isOn: !device.isOn),
              child: SizedBox(
                width: 164,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        widthFactor: 1,
                        heightFactor: device.kind.hasLevel
                            ? fill
                            : device.isOn
                            ? 1
                            : 0,
                        child: ColoredBox(color: scheme.primary),
                      ),
                    ),
                    Icon(
                      isLock && !device.isOn
                          ? Icons.lock_open_rounded
                          : deviceIcon(device.kind),
                      size: 64,
                      color:
                          device.isOn && (fill >= 0.5 || !device.kind.hasLevel)
                          ? scheme.onPrimary
                          : scheme.onSurface,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(device.status, style: context.text.titleLarge),
        Text(
          isLock
              ? 'Tap to ${device.isOn ? 'unlock' : 'lock'}'
              : 'Tap to turn ${device.isOn ? 'off' : 'on'}',
          style: context.text.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (device.kind.hasLevel)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _LevelSlider(key: ValueKey(device.level), device: device),
          ),
        if (isLock)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OutlinedButton.icon(
              onPressed: device.isOn ? () => _useCode(context) : null,
              icon: const Icon(Icons.dialpad_rounded),
              label: const Text('Try a door code'),
            ),
          ),
      ],
    );
  }
}

class _LevelSlider extends StatefulWidget {
  const _LevelSlider({super.key, required this.device});

  final Device device;

  @override
  State<_LevelSlider> createState() => _LevelSliderState();
}

class _LevelSliderState extends State<_LevelSlider> {
  late double _value = widget.device.level.toDouble();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Slider(
          value: _value.clamp(1, 100),
          min: 1,
          max: 100,
          semanticFormatterCallback: (v) => '${v.round()} percent',
          onChanged: (v) => setState(() => _value = v),
          onChangeEnd: (v) => HomeController.of(
            context,
          ).setDevice(widget.device.copyWith(level: v.round(), isOn: true)),
        ),
      ),
      SizedBox(
        width: 48,
        child: Text(
          '${_value.round()}%',
          textAlign: TextAlign.end,
          style: context.text.titleSmall,
        ),
      ),
    ],
  );
}

class _SensorPanel extends StatelessWidget {
  const _SensorPanel({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        IconBadge(
          deviceIcon(device.kind),
          size: 88,
          color: device.isOn ? context.colors.error : null,
        ),
        const SizedBox(height: 14),
        Text(device.status, style: context.text.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Test mode sends the same signal as the real sensor, so you can check '
          'alarms and routines.',
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => HomeController.of(
            context,
          ).reportSensor(device, isOn: !device.isOn),
          icon: const Icon(Icons.sensors_rounded),
          label: Text(device.isOn ? 'Clear test signal' : 'Send test signal'),
        ),
      ],
    ),
  );
}

class _OfflinePanel extends StatelessWidget {
  const _OfflinePanel();

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        IconBadge(
          Icons.wifi_off_rounded,
          size: 88,
          color: context.colors.error,
        ),
        const SizedBox(height: 14),
        Text('This device is offline', style: context.text.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Check its power and that it is in Wi-Fi range. Controls return as '
          'soon as it reconnects.',
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
