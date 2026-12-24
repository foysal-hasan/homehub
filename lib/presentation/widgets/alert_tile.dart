import 'package:homehub/core/core.dart';

import '../../domain/energy.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../cubits/home_settings_cubit.dart';
import '../pages/device_page.dart';
import '../pages/energy_page.dart';
import 'looks.dart';

/// Current alerts, rebuilt whenever anything they depend on changes.
List<HomeAlert> watchAlerts(BuildContext context) {
  final settings = context.watch<HomeSettingsCubit>().state;
  final now = DateTime.now();
  return buildAlerts(
    devices: context.watch<CollectionCubit<Device>>().items,
    events: context.watch<CollectionCubit<ActivityEvent>>().items,
    mode: settings.mode,
    budget: BudgetForecast.build(
      context.watch<CollectionCubit<EnergyDay>>().items,
      settings.tariff,
      settings.budgetCents,
      now,
    ),
    loadLimit: settings.loadLimit,
    now: now,
    dismissed: settings.dismissed,
  );
}

class AlertTile extends StatelessWidget {
  const AlertTile(this.alert, {super.key, this.isDismissible = false});

  final HomeAlert alert;
  final bool isDismissible;

  void _open(BuildContext context) {
    final deviceId = alert.deviceId;
    context.push<void>(
      deviceId == null ? const EnergyPage() : DevicePage(id: deviceId),
    );
  }

  void _dismiss(BuildContext context) {
    final cubit = context.read<HomeSettingsCubit>()..dismiss(alert.id);
    context.showUndo('Alert dismissed', () => cubit.restore(alert.id));
  }

  @override
  Widget build(BuildContext context) {
    final tone = alert.isUrgent
        ? context.colors.error
        : const Color(0xFFB45309);
    return AppCard(
      onTap: () => _open(context),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          IconBadge(alertIcon(alert.kind), color: tone, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alert.title, style: context.text.titleSmall),
                Text(
                  alert.detail,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isDismissible)
            IconButton(
              tooltip: 'Dismiss',
              onPressed: () => _dismiss(context),
              icon: const Icon(Icons.close_rounded, size: 20),
            )
          else
            const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.chevron_right_rounded),
            ),
        ],
      ),
    );
  }
}
