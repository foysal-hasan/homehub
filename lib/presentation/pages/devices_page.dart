import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/device_tile.dart';
import '../widgets/looks.dart';
import 'device_form.dart';
import 'device_page.dart';

/// Searchable inventory of every device.
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final _query = TextEditingController();
  DeviceFilter _filter = DeviceFilter.all;
  DeviceSort _sort = DeviceSort.name;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static String _filterLabel(DeviceFilter filter) => switch (filter) {
    DeviceFilter.all => 'All',
    DeviceFilter.on => 'On',
    DeviceFilter.offline => 'Offline',
    DeviceFilter.lowBattery => 'Low battery',
    DeviceFilter.sensors => 'Sensors',
  };

  static String _sortLabel(DeviceSort sort) => switch (sort) {
    DeviceSort.name => 'Name',
    DeviceSort.room => 'Room',
    DeviceSort.power => 'Power use',
  };

  @override
  Widget build(BuildContext context) {
    final rooms = {
      for (final r in context.watch<CollectionCubit<Room>>().items)
        r.id: r.name,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: [
          PopupMenuButton<DeviceSort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.swap_vert_rounded),
            initialValue: _sort,
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (_) => [
              for (final sort in DeviceSort.values)
                PopupMenuItem(value: sort, child: Text(_sortLabel(sort))),
            ],
          ),
          IconButton(
            tooltip: 'Add device',
            onPressed: () => context.push<void>(const DeviceFormPage()),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: CollectionView<Device>(
        empty: EmptyState(
          icon: Icons.devices_other_rounded,
          title: 'No devices yet',
          message: 'Pair your first light, plug or sensor.',
          actionLabel: 'Add device',
          onAction: () => context.push<void>(const DeviceFormPage()),
        ),
        builder: (context, all) {
          final devices = findDevices(
            all,
            roomNames: rooms,
            query: _query.text,
            filter: _filter,
            sort: _sort,
          );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: SearchField(
                  controller: _query,
                  hint: 'Name, type or room',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              ChoiceChips<DeviceFilter>(
                values: DeviceFilter.values,
                selected: _filter,
                labelOf: _filterLabel,
                onSelected: (filter) => setState(() => _filter = filter),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              Expanded(
                child: devices.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching devices',
                        actionLabel: 'Clear filters',
                        onAction: () => setState(() {
                          _query.clear();
                          _filter = DeviceFilter.all;
                        }),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                        itemCount: devices.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (_, i) => _DeviceRow(
                          devices[i],
                          room: rooms[devices[i].roomId] ?? 'No room',
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow(this.device, {required this.room});

  final Device device;
  final String room;

  @override
  Widget build(BuildContext context) {
    final unit = context.select((HomeSettingsCubit c) => c.state.unit);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconBadge(
        deviceIcon(device.kind),
        color: device.isOnline ? null : context.colors.error,
      ),
      title: Text(device.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '$room, ${deviceStatus(device, unit)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: device.hasLowBattery
          ? Pill(
              '${device.battery}%',
              color: context.colors.error,
              icon: Icons.battery_alert_rounded,
            )
          : device.isControllable
          ? Switch(
              value: device.isOn,
              onChanged: (v) => toggleDevice(context, device, isOn: v),
            )
          : null,
      onTap: () => context.push<void>(DevicePage(id: device.id)),
    );
  }
}
