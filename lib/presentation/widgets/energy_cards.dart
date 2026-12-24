import 'package:homehub/core/core.dart';

import '../../domain/energy.dart';
import '../../domain/home.dart';
import '../cubits/home_settings_cubit.dart';
import '../pages/device_page.dart';
import 'looks.dart';

class BudgetCard extends StatelessWidget {
  const BudgetCard(this.forecast, {super.key, required this.settings});

  final BudgetForecast forecast;
  final HomeSettings settings;

  @override
  Widget build(BuildContext context) {
    final tone = forecast.willExceed
        ? toneOf(context, const Color(0xFFB45309))
        : context.colors.primary;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          ProgressRing(
            value: forecast.used,
            size: 104,
            thickness: 11,
            color: tone,
            child: Text(
              Fmt.percent(forecast.used),
              style: context.text.titleLarge,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.money(forecast.spentCents),
                  style: context.text.headlineSmall,
                ),
                Text(
                  'of ${settings.money(forecast.budgetCents)} this month',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  forecast.willExceed
                      ? 'Heading for ${settings.money(forecast.projectedCents)}, '
                            '${settings.money(forecast.projectedCents - forecast.budgetCents)} over'
                      : 'On track for ${settings.money(forecast.projectedCents)}',
                  style: context.text.titleSmall?.copyWith(color: tone),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LiveLoad extends StatelessWidget {
  const LiveLoad({super.key});

  @override
  Widget build(BuildContext context) {
    final active =
        context
            .watch<CollectionCubit<Device>>()
            .items
            .where((d) => d.currentWatts > 0)
            .toList()
          ..sort((a, b) => b.currentWatts.compareTo(a.currentWatts));
    if (active.isEmpty) {
      return Text(
        'Everything is switched off.',
        style: context.text.bodyMedium,
      );
    }
    return Column(
      children: [
        for (final device in active.take(6))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: IconBadge(deviceIcon(device.kind), size: 40),
            title: Text(device.name),
            trailing: Text(
              '${device.currentWatts.round()} W',
              style: context.text.titleSmall,
            ),
            onTap: () => context.push<void>(DevicePage(id: device.id)),
          ),
      ],
    );
  }
}
