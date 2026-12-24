import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../cubits/home_controller.dart';
import '../cubits/home_settings_cubit.dart';
import '../pages/device_page.dart';
import 'looks.dart';

/// Switches [device], asking first before a door is unlocked.
Future<void> toggleDevice(
  BuildContext context,
  Device device, {
  required bool isOn,
}) async {
  if (device.kind == DeviceKind.lock && !isOn) {
    final confirmed = await context.confirm(
      title: 'Unlock ${device.name}?',
      message: 'Anyone at the door will be able to enter.',
      action: 'Unlock',
    );
    if (!confirmed || !context.mounted) return;
  }
  HomeController.of(context).setDevice(device.copyWith(isOn: isOn));
}

/// Status line in the user's temperature unit.
String deviceStatus(Device device, TemperatureUnit unit) {
  final measured = device.measured;
  if (device.kind == DeviceKind.thermostat &&
      device.isOnline &&
      measured != null) {
    final now = unit.format(measured, decimals: 1);
    return device.isOn ? '$now, target ${unit.format(device.level)}' : now;
  }
  return device.status;
}

class DeviceTile extends StatelessWidget {
  const DeviceTile(this.device, {super.key, this.caption});

  final Device device;

  /// Replaces the status line, for example with a room name.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final isLit = device.isOn && device.isOnline && !device.kind.isSensor;
    final foreground = isLit ? scheme.onPrimary : scheme.onSurface;
    final muted = isLit
        ? scheme.onPrimary.withValues(alpha: 0.88)
        : scheme.onSurfaceVariant;
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    return AppCard(
      color: isLit ? scheme.primary : null,
      onTap: () => context.push<void>(DevicePage(id: device.id)),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                device.kind == DeviceKind.lock && !device.isOn
                    ? Icons.lock_open_rounded
                    : deviceIcon(device.kind),
                color: device.isOnline ? foreground : scheme.outline,
              ),
              const Spacer(),
              if (device.isControllable)
                Switch(
                  key: ValueKey('switch_${device.id}'),
                  value: device.isOn,
                  activeThumbColor: scheme.primary,
                  activeTrackColor: scheme.onPrimary,
                  onChanged: (v) => toggleDevice(context, device, isOn: v),
                )
              else
                SizedBox(
                  height: 48,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      device.isOnline
                          ? Icons.sensors_rounded
                          : Icons.wifi_off_rounded,
                      size: 20,
                      color: device.isOnline ? scheme.primary : scheme.error,
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            device.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleSmall?.copyWith(color: foreground),
          ),
          const SizedBox(height: 2),
          Text(
            caption ?? deviceStatus(device, unit),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}

/// Two-column device grid that sizes itself inside a scroll view.
class DeviceGrid extends StatelessWidget {
  const DeviceGrid(this.devices, {super.key});

  final List<Device> devices;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 220,
      mainAxisExtent: 128,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
    ),
    itemCount: devices.length,
    itemBuilder: (_, i) => DeviceTile(devices[i]),
  );
}
