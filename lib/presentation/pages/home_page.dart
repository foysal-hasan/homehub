import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../../domain/scene.dart';
import '../widgets/alert_tile.dart';
import '../widgets/device_tile.dart';
import '../widgets/looks.dart';
import '../widgets/mode_card.dart';
import '../widgets/room_card.dart';
import '../widgets/scene_button.dart';
import 'devices_page.dart';
import 'inbox_page.dart';
import 'rooms_page.dart';
import 'settings.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static String _greeting(int hour) => switch (hour) {
    < 5 => 'Good night',
    < 12 => 'Good morning',
    < 18 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final name = context.select((AccountCubit c) => c.state.user?.name ?? '');
    final alerts = watchAlerts(context);
    final scenes = context.watch<CollectionCubit<HomeScene>>().items;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_greeting(DateTime.now().hour)}, ${name.split(' ').first}',
        ),
        actions: [
          IconButton(
            tooltip: 'Alerts and activity',
            onPressed: () => context.push<void>(const InboxPage()),
            icon: Badge.count(
              count: alerts.length,
              isLabelVisible: alerts.isNotEmpty,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push<void>(const HomeSettingsPage()),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: CollectionView<Device>(
        builder: (context, devices) {
          final favourites = devices.where((d) => d.isFavourite).toList();
          return RefreshIndicator(
            onRefresh: context.read<CollectionCubit<Device>>().load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                const ModeCard(),
                if (alerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AlertTile(alerts.first),
                ],
                if (scenes.isNotEmpty) ...[
                  SectionHeader(
                    'Scenes',
                    actionLabel: 'See all',
                    onAction: () => AppShell.goTo(context, 2),
                  ),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: scenes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => SceneButton(scenes[i]),
                    ),
                  ),
                ],
                SectionHeader(
                  'Favourites',
                  actionLabel: 'All ${devices.length} devices',
                  onAction: () => context.push<void>(const DevicesPage()),
                ),
                if (favourites.isEmpty)
                  const AppCard(
                    child: Row(
                      children: [
                        IconBadge(Icons.star_outline_rounded),
                        SizedBox(width: 14),
                        Expanded(
                          child: Text('Star a device to keep it one tap away.'),
                        ),
                      ],
                    ),
                  )
                else
                  DeviceGrid(favourites),
                SectionHeader(
                  'Rooms',
                  actionLabel: 'Manage',
                  onAction: () => context.push<void>(const RoomsPage()),
                ),
                const RoomGrid(),
              ],
            ),
          );
        },
      ),
    );
  }
}
