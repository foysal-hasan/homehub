import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/home.dart';
import '../../domain/safety.dart';
import '../cubits/home_settings_cubit.dart';
import '../widgets/device_tile.dart';
import '../widgets/event_tile.dart';
import '../widgets/looks.dart';
import '../widgets/mode_card.dart';
import 'inbox_page.dart';
import 'member_form.dart';

class SafetyPage extends StatelessWidget {
  const SafetyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final events = context
        .watch<CollectionCubit<ActivityEvent>>()
        .items
        .where((e) => e.source == EventSource.security)
        .take(4)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Safety')),
      body: CollectionView<Device>(
        builder: (context, devices) {
          final watched = devices
              .where((d) => d.kind == DeviceKind.lock || d.kind.isSensor)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              _StatusCard(issues: armingIssues(devices)),
              const SectionHeader('Doors and sensors'),
              if (watched.isEmpty)
                const Text('Add a lock or sensor to watch your doors.')
              else
                DeviceGrid(watched),
              SectionHeader(
                'People',
                actionLabel: 'Add person',
                onAction: () => context.push<void>(const MemberFormPage()),
              ),
              const _People(),
              SectionHeader(
                'Security log',
                actionLabel: 'See all',
                onAction: () =>
                    context.push<void>(const InboxPage(initialTab: 1)),
              ),
              if (events.isEmpty) const Text('Nothing has happened yet.'),
              for (final event in events) EventTile(event),
            ],
          );
        },
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.issues});

  final List<Device> issues;

  @override
  Widget build(BuildContext context) {
    final mode = context.select((HomeSettingsCubit c) => c.state.mode);
    final isSecure = issues.isEmpty;
    final tone = toneOf(
      context,
      isSecure ? const Color(0xFF15803D) : const Color(0xFFB45309),
    );
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                isSecure
                    ? Icons.verified_user_rounded
                    : Icons.gpp_maybe_rounded,
                color: tone,
                size: 56,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSecure ? 'Doors are secure' : 'Check your doors',
                      style: context.text.titleLarge,
                    ),
                    Text(
                      isSecure
                          ? 'Everything is locked and closed.'
                          : issues
                                .map(
                                  (d) =>
                                      '${d.name} is ${d.status.toLowerCase()}',
                                )
                                .join(', '),
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<HomeMode>(
              showSelectedIcon: false,
              segments: [
                for (final m in HomeMode.values)
                  ButtonSegment(
                    value: m,
                    icon: Icon(modeIcon(m), size: 18),
                    label: Text(m.label),
                  ),
              ],
              selected: {mode},
              onSelectionChanged: (v) => changeMode(context, v.first),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            mode.isArmed
                ? 'Armed. Any movement or opened door raises an alarm.'
                : 'Not armed. Sensors only write to the log.',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _People extends StatelessWidget {
  const _People();

  static String _access(Member member, DateTime now) {
    if (member.role != MemberRole.guest) return member.role.label;
    if (member.isExpired(now)) return 'Guest, pass expired';
    return 'Guest until ${Fmt.weekday(member.accessUntil!)}';
  }

  @override
  Widget build(BuildContext context) => CollectionView<Member>(
    builder: (context, members) {
      final now = DateTime.now();
      return Card(
        child: Column(
          children: [
            for (final (i, member) in members.indexed) ...[
              if (i > 0) const Divider(indent: 72),
              ListTile(
                leading: Opacity(
                  opacity: member.isExpired(now) ? 0.45 : 1,
                  child: Avatar(member.name, size: 40),
                ),
                title: Text(member.name),
                subtitle: Text(_access(member, now)),
                trailing: Icon(
                  member.canUnlock(now)
                      ? Icons.key_rounded
                      : Icons.key_off_rounded,
                  size: 20,
                  color: member.canUnlock(now)
                      ? context.colors.primary
                      : context.colors.outline,
                  semanticLabel: member.canUnlock(now)
                      ? 'Can unlock doors'
                      : 'Cannot unlock doors',
                ),
                onTap: () => context.push<void>(MemberFormPage(member: member)),
              ),
            ],
          ],
        ),
      );
    },
  );
}
