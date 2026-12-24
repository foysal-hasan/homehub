import 'package:homehub/core/core.dart';

import '../../domain/safety.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/alert_tile.dart';
import '../widgets/event_tile.dart';

/// Alerts that need action and the full activity log.
class InboxPage extends StatelessWidget {
  const InboxPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex: initialTab,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Inbox'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Alerts'),
            Tab(text: 'Activity'),
          ],
        ),
      ),
      body: const TabBarView(children: [_Alerts(), _Activity()]),
    ),
  );
}

class _Alerts extends StatelessWidget {
  const _Alerts();

  @override
  Widget build(BuildContext context) {
    final alerts = watchAlerts(context);
    final settings = context.watch<HomeSettingsCubit>();
    if (alerts.isEmpty) {
      return EmptyState(
        icon: Icons.verified_user_outlined,
        title: 'All clear',
        message: 'Open doors, empty batteries and high bills show up here.',
        actionLabel: settings.state.dismissed.isEmpty
            ? null
            : 'Show dismissed alerts',
        onAction: () =>
            settings.save(settings.state.copyWith(dismissed: const {})),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      itemCount: alerts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => AlertTile(alerts[i], isDismissible: true),
    );
  }
}

class _Activity extends StatefulWidget {
  const _Activity();

  @override
  State<_Activity> createState() => _ActivityState();
}

class _ActivityState extends State<_Activity> {
  EventSource? _source;

  static String _dayLabel(DateTime day) {
    final now = DateTime.now();
    if (day.isSameDay(now)) return 'Today';
    if (day.isSameDay(DateTime(now.year, now.month, now.day - 1))) {
      return 'Yesterday';
    }
    return Fmt.weekday(day);
  }

  @override
  Widget build(BuildContext context) => CollectionView<ActivityEvent>(
    empty: const EmptyState(
      icon: Icons.history_rounded,
      title: 'Nothing yet',
      message: 'Every change in your home is recorded here.',
    ),
    builder: (context, all) {
      final events =
          all.where((e) => _source == null || e.source == _source).toList()
            ..sort((a, b) => b.at.compareTo(a.at));
      return Column(
        children: [
          ChoiceChips<EventSource?>(
            values: const [null, ...EventSource.values],
            selected: _source,
            labelOf: (s) => s?.label ?? 'All',
            onSelected: (s) => setState(() => _source = s),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          ),
          Expanded(
            child: events.isEmpty
                ? EmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'No activity from ${_source!.label.toLowerCase()}',
                    actionLabel: 'Clear filters',
                    onAction: () => setState(() => _source = null),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    itemCount: events.length,
                    itemBuilder: (context, i) {
                      final event = events[i];
                      final startsDay =
                          i == 0 || !events[i - 1].at.isSameDay(event.at);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (startsDay)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 14,
                                bottom: 4,
                              ),
                              child: Text(
                                _dayLabel(event.at),
                                style: context.text.titleSmall?.copyWith(
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          EventTile(event),
                        ],
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}
