import 'package:homehub/core/core.dart';

import '../../domain/energy.dart';
import '../../domain/home.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/looks.dart';
import 'room_page.dart';
import 'settings.dart';
import '../widgets/energy_cards.dart';

class EnergyPage extends StatefulWidget {
  const EnergyPage({super.key});

  @override
  State<EnergyPage> createState() => _EnergyPageState();
}

class _EnergyPageState extends State<EnergyPage> {
  EnergyRange _range = EnergyRange.week;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<HomeSettingsCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Energy'),
        actions: [
          IconButton(
            tooltip: 'Tariff and budget',
            onPressed: () => context.push<void>(const HomeSettingsPage()),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: CollectionView<EnergyDay>(
        empty: const EmptyState(
          icon: Icons.bolt_outlined,
          title: 'No readings yet',
          message: 'Your meter reports once a day.',
        ),
        builder: (context, all) {
          final now = DateTime.now();
          final report = EnergyReport.build(all, _range, settings.tariff, now);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              BudgetCard(
                BudgetForecast.build(
                  all,
                  settings.tariff,
                  settings.budgetCents,
                  now,
                ),
                settings: settings,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text('Usage', style: context.text.titleLarge),
                  ),
                  ChoiceChips<EnergyRange>(
                    values: EnergyRange.values,
                    selected: _range,
                    labelOf: (r) => r.label,
                    onSelected: (r) => setState(() => _range = r),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _UsageCard(report: report, range: _range, settings: settings),
              const SectionHeader('By room'),
              _RoomSplit(report: report),
              const SectionHeader('Using power now'),
              const LiveLoad(),
            ],
          );
        },
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard({
    required this.report,
    required this.range,
    required this.settings,
  });

  final EnergyReport report;
  final EnergyRange range;
  final HomeSettings settings;

  @override
  Widget build(BuildContext context) {
    final days = report.days;
    final change = report.change;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${totalKwh(days).toStringAsFixed(1)} kWh',
                  style: context.text.titleLarge,
                ),
              ),
              if (change != null)
                Pill(
                  '${change <= 0 ? 'Down' : 'Up'} ${Fmt.percent(change.abs())}',
                  color: toneOf(
                    context,
                    change <= 0
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                  icon: change <= 0
                      ? Icons.south_east_rounded
                      : Icons.north_east_rounded,
                ),
            ],
          ),
          Text(
            '${settings.money(report.costCents)}, '
            'average ${averageKwh(days).toStringAsFixed(1)} kWh a day',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          if (range == EnergyRange.week)
            BarChart(
              points: [
                for (final d in days)
                  ChartPoint(Fmt.pattern('E', d.date), d.kwh),
              ],
              highlight: days.length - 1,
              format: (v) => v.toStringAsFixed(1),
            )
          else
            LineChart(
              values: [for (final d in days) d.kwh],
              labels: days.isEmpty
                  ? const []
                  : [
                      Fmt.dayMonth(days.first.date),
                      Fmt.dayMonth(days[days.length ~/ 2].date),
                      Fmt.dayMonth(days.last.date),
                    ],
            ),
        ],
      ),
    );
  }
}

class _RoomSplit extends StatelessWidget {
  const _RoomSplit({required this.report});

  final EnergyReport report;

  @override
  Widget build(BuildContext context) {
    final rooms = {
      for (final r in context.watch<CollectionCubit<Room>>().items) r.id: r,
    };
    final total = totalKwh(report.days);
    final entries = report.byRoom.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Column(
        children: [
          for (final MapEntry(key: id, value: kwh) in entries)
            ListTile(
              leading: IconBadge(
                rooms[id] == null
                    ? Icons.meeting_room_outlined
                    : roomLook(rooms[id]!.kind).icon,
                color: rooms[id] == null
                    ? null
                    : roomLook(rooms[id]!.kind).color,
                size: 40,
              ),
              title: Text(rooms[id]?.name ?? 'Removed room'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : kwh / total,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              trailing: SizedBox(
                width: 72,
                child: Text(
                  '${kwh.toStringAsFixed(1)} kWh',
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall,
                ),
              ),
              onTap: rooms[id] == null
                  ? null
                  : () => context.push<void>(RoomPage(id: id)),
            ),
        ],
      ),
    );
  }
}
