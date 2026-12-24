import 'package:homehub/core/core.dart';

import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../pages/device_page.dart';
import 'looks.dart';

class EventTile extends StatelessWidget {
  const EventTile(this.event, {super.key, this.isLinked = true});

  final ActivityEvent event;

  /// Opens the device when tapped.
  final bool isLinked;

  @override
  Widget build(BuildContext context) {
    final deviceId = event.deviceId;
    final exists =
        deviceId != null &&
        context.read<CollectionCubit<Device>>().byId(deviceId) != null;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconBadge(
        event.isAlarm
            ? Icons.notification_important_rounded
            : sourceIcon(event.source),
        size: 40,
        color: event.isAlarm ? context.colors.error : null,
      ),
      title: Text(event.title),
      subtitle: Text(event.detail),
      trailing: Text(Fmt.time(event.at), style: context.text.bodySmall),
      onTap: isLinked && exists
          ? () => context.push<void>(DevicePage(id: deviceId))
          : null,
    );
  }
}
