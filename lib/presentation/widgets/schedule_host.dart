import 'dart:async';

import 'package:homehub/core/core.dart';

import '../cubits/home_controller.dart';

/// Runs due routines and heating periods while the app is open.
class ScheduleHost extends StatefulWidget {
  const ScheduleHost({super.key, required this.child});

  final Widget child;

  @override
  State<ScheduleHost> createState() => _ScheduleHostState();
}

class _ScheduleHostState extends State<ScheduleHost> {
  late final Timer _timer;
  DateTime _checked = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _tick());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _tick() {
    final now = DateTime.now();
    // After a long suspension only the last hour is replayed.
    final earliest = now.subtract(const Duration(hours: 1));
    final from = _checked.isBefore(earliest) ? earliest : _checked;
    _checked = now;
    HomeController.of(context).runSchedules(from, now);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
