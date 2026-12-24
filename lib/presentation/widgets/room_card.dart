import 'package:homehub/core/core.dart';

import '../../domain/climate.dart';
import '../../domain/home.dart';
import '../cubits/home_settings_cubit.dart';
import '../pages/room_page.dart';
import 'looks.dart';

String roomSummary(List<Device> devices, TemperatureUnit unit) {
  final on = devices
      .where((d) => d.isOn && d.isControllable && d.kind != DeviceKind.lock)
      .length;
  final temperature = averageTemperature(devices);
  return [
    if (devices.isEmpty) 'No devices' else '$on of ${devices.length} on',
    if (temperature != null) unit.format(temperature, decimals: 1),
  ].join(', ');
}

class RoomGrid extends StatelessWidget {
  const RoomGrid({super.key});

  @override
  Widget build(BuildContext context) => CollectionView<Room>(
    empty: const AppCard(child: Text('Add a room to group your devices.')),
    builder: (context, rooms) => GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisExtent: 120,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: rooms.length,
      itemBuilder: (_, i) => RoomCard(rooms[i]),
    ),
  );
}

class RoomCard extends StatelessWidget {
  const RoomCard(this.room, {super.key});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final devices = context
        .watch<CollectionCubit<Device>>()
        .items
        .where((d) => d.roomId == room.id)
        .toList();
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    final look = roomLook(room.kind);
    return ArtTile(
      color: look.color,
      seed: room.kind.index + 2,
      radius: 24,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push<void>(RoomPage(id: room.id)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(look.icon, color: Colors.white, size: 26),
                const Spacer(),
                Text(
                  room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  roomSummary(devices, unit),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
