import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../../domain/scene.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/device_control.dart';
import '../widgets/event_tile.dart';
import '../widgets/looks.dart';
import 'automation_form.dart';
import 'device_form.dart';
import 'inbox_page.dart';
import 'room_page.dart';
import 'scene_form.dart';

class DevicePage extends StatelessWidget {
  const DevicePage({super.key, required this.id});

  final String id;

  Future<void> _remove(BuildContext context, Device device) async {
    final confirmed = await context.confirm(
      title: 'Remove ${device.name}?',
      message: 'Scenes and routines will skip it.',
      action: 'Remove',
    );
    if (!confirmed || !context.mounted) return;
    final cubit = context.read<CollectionCubit<Device>>()..remove(id);
    context
      ..showUndo('${device.name} removed', () => cubit.add(device))
      ..pop<void>();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CollectionCubit<Device>>();
    final device = cubit.byId(id);
    if (device == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.devices_other_rounded,
          title: 'Device removed',
        ),
      );
    }
    final events = context
        .watch<CollectionCubit<ActivityEvent>>()
        .items
        .where((e) => e.deviceId == id)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(device.name),
        actions: [
          IconButton(
            tooltip: device.isFavourite
                ? 'Remove from favourites'
                : 'Add to favourites',
            onPressed: () =>
                cubit.update(device.copyWith(isFavourite: !device.isFavourite)),
            icon: Icon(
              device.isFavourite
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              color: device.isFavourite ? context.colors.tertiary : null,
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: () => context.push<void>(DeviceFormPage(device: device)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => _remove(context, device),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          DeviceControl(device: device),
          const SizedBox(height: 20),
          _Facts(device: device),
          _UsedBy(device: device),
          SectionHeader(
            'Recent activity',
            actionLabel: events.length > 3 ? 'See all' : null,
            onAction: () => context.push<void>(const InboxPage(initialTab: 1)),
          ),
          if (events.isEmpty)
            Text(
              'Changes to this device will appear here.',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          for (final event in events.take(3)) EventTile(event, isLinked: false),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final room = context.watch<CollectionCubit<Room>>().byId(device.roomId);
    final settings = context.watch<HomeSettingsCubit>().state;
    final watts = device.currentWatts;
    final hourly = (watts / 1000 * settings.tariff.peak).round();
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.meeting_room_outlined),
            title: Text(room?.name ?? 'No room'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: room == null
                ? null
                : () => context.push<void>(RoomPage(id: room.id)),
          ),
          if (device.kind.watts > 0) ...[
            const Divider(indent: 16),
            ListTile(
              leading: const Icon(Icons.bolt_outlined),
              title: Text('${watts.round()} W now'),
              trailing: Text(
                watts == 0
                    ? 'No cost'
                    : hourly == 0
                    ? 'Under ${settings.money(1)} an hour'
                    : '${settings.money(hourly)} an hour',
                style: context.text.bodyMedium,
              ),
            ),
          ],
          if (device.battery != null) ...[
            const Divider(indent: 16),
            ListTile(
              leading: Icon(
                device.hasLowBattery
                    ? Icons.battery_alert_rounded
                    : Icons.battery_full_rounded,
                color: device.hasLowBattery ? context.colors.error : null,
              ),
              title: const Text('Battery'),
              trailing: Text(
                '${device.battery}%',
                style: context.text.bodyMedium,
              ),
            ),
          ],
          if (device.changedAt != null) ...[
            const Divider(indent: 16),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(device.isOnline ? 'Last change' : 'Last seen'),
              trailing: Text(
                Fmt.ago(device.changedAt!),
                style: context.text.bodyMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Scenes and routines that include the device.
class _UsedBy extends StatelessWidget {
  const _UsedBy({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final scenes = context
        .watch<CollectionCubit<HomeScene>>()
        .items
        .where((s) => s.steps.any((step) => step.deviceId == device.id))
        .toList();
    final routines = context
        .watch<CollectionCubit<Automation>>()
        .items
        .where(
          (a) =>
              a.triggerDeviceId == device.id || a.actionDeviceId == device.id,
        )
        .toList();
    final heating = context
        .watch<CollectionCubit<HeatingBlock>>()
        .items
        .where((b) => b.deviceId == device.id)
        .length;
    if (scenes.isEmpty && routines.isEmpty && heating == 0) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Used by'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final scene in scenes)
              ActionChip(
                avatar: Icon(sceneLook(scene.look).icon, size: 18),
                label: Text(scene.name),
                onPressed: () =>
                    context.push<void>(SceneFormPage(scene: scene)),
              ),
            for (final routine in routines)
              ActionChip(
                avatar: Icon(triggerIcon(routine.trigger), size: 18),
                label: Text(routine.name),
                onPressed: () =>
                    context.push<void>(AutomationFormPage(routine: routine)),
              ),
            if (heating > 0) Pill('$heating heating periods'),
          ],
        ),
      ],
    );
  }
}
