import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../cubits/home_controller.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/device_tile.dart';
import '../widgets/looks.dart';
import '../widgets/room_card.dart';
import 'device_form.dart';
import 'rooms_page.dart';

class RoomPage extends StatelessWidget {
  const RoomPage({super.key, required this.id});

  final String id;

  void _turnOff(BuildContext context, Room room) {
    final cubit = context.read<CollectionCubit<Device>>();
    final before = cubit.items;
    final count = HomeController.of(context).turnOffRoom(room);
    if (count == 0) {
      context.toast('Nothing is on in ${room.name}');
      return;
    }
    context.showUndo('$count turned off', () {
      for (final device in before) {
        final current = cubit.byId(device.id);
        if (current != null && current.isOn != device.isOn) {
          cubit.update(device);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final room = context.watch<CollectionCubit<Room>>().byId(id);
    if (room == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.meeting_room_outlined,
          title: 'Room removed',
        ),
      );
    }
    final devices = context
        .watch<CollectionCubit<Device>>()
        .items
        .where((d) => d.roomId == id)
        .toList();
    final controls = devices.where((d) => !d.kind.isSensor).toList();
    final sensors = devices.where((d) => d.kind.isSensor).toList();
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    final look = roomLook(room.kind);
    return Scaffold(
      appBar: AppBar(
        title: Text(room.name),
        actions: [
          IconButton(
            tooltip: 'Edit room',
            onPressed: () => context.sheet<void>((_) => RoomForm(room: room)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Add device',
            onPressed: () =>
                context.push<void>(DeviceFormPage(initialRoomId: id)),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ArtTile(
            color: look.color,
            seed: room.kind.index + 2,
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(look.icon, color: Colors.white, size: 44),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roomSummary(devices, unit),
                          style: context.text.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${room.floor}, ${totalWatts(devices).round()} W now',
                          style: context.text.bodySmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Turn everything off',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: look.color,
                    ),
                    onPressed: () => _turnOff(context, room),
                    icon: const Icon(Icons.power_settings_new_rounded),
                  ),
                ],
              ),
            ),
          ),
          if (devices.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: EmptyState(
                icon: Icons.devices_other_rounded,
                title: 'No devices here yet',
                message: 'Pair one or move it here from another room.',
                actionLabel: 'Add device',
                onAction: () =>
                    context.push<void>(DeviceFormPage(initialRoomId: id)),
              ),
            ),
          if (controls.isNotEmpty) ...[
            const SectionHeader('Devices'),
            DeviceGrid(controls),
          ],
          if (sensors.isNotEmpty) ...[
            const SectionHeader('Sensors'),
            DeviceGrid(sensors),
          ],
        ],
      ),
    );
  }
}
