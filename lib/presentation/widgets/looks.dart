import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../../domain/scene.dart';

IconData deviceIcon(DeviceKind kind) => switch (kind) {
  DeviceKind.light => Icons.lightbulb_rounded,
  DeviceKind.plug => Icons.power_rounded,
  DeviceKind.tv => Icons.tv_rounded,
  DeviceKind.speaker => Icons.speaker_rounded,
  DeviceKind.fan => Icons.wind_power_rounded,
  DeviceKind.blind => Icons.blinds_rounded,
  DeviceKind.lock => Icons.lock_rounded,
  DeviceKind.thermostat => Icons.thermostat_rounded,
  DeviceKind.contact => Icons.sensor_door_rounded,
  DeviceKind.motion => Icons.directions_run_rounded,
};

({IconData icon, Color color}) roomLook(RoomKind kind) => switch (kind) {
  RoomKind.living => (icon: Icons.weekend_rounded, color: Color(0xFF0B6FA4)),
  RoomKind.kitchen => (
    icon: Icons.countertops_rounded,
    color: Color(0xFFB45309),
  ),
  RoomKind.bedroom => (icon: Icons.king_bed_rounded, color: Color(0xFF5B4BC4)),
  RoomKind.office => (icon: Icons.desk_rounded, color: Color(0xFF0F766E)),
  RoomKind.garage => (icon: Icons.garage_rounded, color: Color(0xFF475569)),
  RoomKind.bathroom => (icon: Icons.bathtub_rounded, color: Color(0xFF0E7490)),
  RoomKind.garden => (icon: Icons.yard_rounded, color: Color(0xFF3F7D20)),
};

({IconData icon, Color color}) sceneLook(SceneLook look) => switch (look) {
  SceneLook.sunrise => (
    icon: Icons.wb_twilight_rounded,
    color: Color(0xFFC2620A),
  ),
  SceneLook.cinema => (icon: Icons.movie_rounded, color: Color(0xFF6D3BC8)),
  SceneLook.night => (icon: Icons.bedtime_rounded, color: Color(0xFF27408B)),
  SceneLook.away => (
    icon: Icons.directions_walk_rounded,
    color: Color(0xFF0F766E),
  ),
  SceneLook.dinner => (
    icon: Icons.restaurant_rounded,
    color: Color(0xFFB83253),
  ),
  SceneLook.focus => (
    icon: Icons.center_focus_strong_rounded,
    color: Color(0xFF0B6FA4),
  ),
};

IconData modeIcon(HomeMode mode) => switch (mode) {
  HomeMode.home => Icons.home_rounded,
  HomeMode.away => Icons.shield_rounded,
  HomeMode.night => Icons.nightlight_rounded,
};

IconData triggerIcon(TriggerKind kind) => switch (kind) {
  TriggerKind.time => Icons.schedule_rounded,
  TriggerKind.sunrise => Icons.wb_sunny_rounded,
  TriggerKind.sunset => Icons.wb_twilight_rounded,
  TriggerKind.device => Icons.sensors_rounded,
};

IconData sourceIcon(EventSource source) => switch (source) {
  EventSource.person => Icons.touch_app_rounded,
  EventSource.scene => Icons.auto_awesome_rounded,
  EventSource.routine => Icons.bolt_rounded,
  EventSource.schedule => Icons.thermostat_rounded,
  EventSource.security => Icons.shield_rounded,
};

IconData alertIcon(AlertKind kind) => switch (kind) {
  AlertKind.alarm => Icons.notification_important_rounded,
  AlertKind.unlocked => Icons.lock_open_rounded,
  AlertKind.offline => Icons.wifi_off_rounded,
  AlertKind.battery => Icons.battery_alert_rounded,
  AlertKind.load => Icons.bolt_rounded,
  AlertKind.budget => Icons.savings_rounded,
};

/// Blue for cool targets through teal and amber to deep orange for warm ones.
Color heatColor(num celsius) {
  const stops = [
    (16, Color(0xFF2F7FC1)),
    (18, Color(0xFF1F8A8C)),
    (20, Color(0xFFC27C0E)),
    (22, Color(0xFFD9580A)),
    (30, Color(0xFFC2320A)),
  ];
  for (var i = 1; i < stops.length; i++) {
    final (from, cool) = stops[i - 1];
    final (to, warm) = stops[i];
    if (celsius <= to) {
      return Color.lerp(
        cool,
        warm,
        ((celsius - from) / (to - from)).clamp(0, 1),
      )!;
    }
  }
  return stops.last.$2;
}

/// [color] as a foreground: lightened in dark mode to stay readable.
Color toneOf(BuildContext context, Color color) {
  if (Theme.of(context).brightness == Brightness.light) return color;
  final hsl = HSLColor.fromColor(color);
  return hsl.lightness >= 0.65 ? color : hsl.withLightness(0.68).toColor();
}

/// Rounded tinted square holding an icon.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 44});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = toneOf(context, color ?? context.colors.primary);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: tone, size: size * 0.5),
    );
  }
}

extension UndoContext on BuildContext {
  /// Confirms a deletion and offers to take it back.
  void showUndo(String message, VoidCallback onUndo) =>
      ScaffoldMessenger.of(this)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            persist: false,
            action: SnackBarAction(label: 'Undo', onPressed: onUndo),
          ),
        );
}
