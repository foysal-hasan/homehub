import 'package:homehub/core/core.dart';

/// Metered consumption of one day, split by room.
class EnergyDay extends Entity {
  const EnergyDay({
    required this.id,
    required this.date,
    required this.byRoom,
    required this.peakShare,
  });

  @override
  final String id;
  final DateTime date;

  /// Room id to kWh.
  final Map<String, double> byRoom;

  /// Part of the day's energy used at the peak rate, 0 to 1.
  final double peakShare;

  double get kwh => byRoom.values.fold(0, (sum, v) => sum + v);

  @override
  List<Object?> get props => [id, date, byRoom, peakShare];
}

/// Two-rate electricity price in cents per kWh.
class Tariff extends Equatable {
  const Tariff({required this.peak, required this.offPeak});

  final int peak;
  final int offPeak;

  int costCents(EnergyDay day) =>
      (day.kwh * (day.peakShare * peak + (1 - day.peakShare) * offPeak))
          .round();

  @override
  List<Object?> get props => [peak, offPeak];
}

enum EnergyRange {
  week('Week', 7),
  month('30 days', 30);

  const EnergyRange(this.label, this.days);

  final String label;
  final int days;
}

double averageKwh(List<EnergyDay> days) =>
    days.isEmpty ? 0 : totalKwh(days) / days.length;

double totalKwh(Iterable<EnergyDay> days) =>
    days.fold(0, (sum, d) => sum + d.kwh);

class EnergyReport {
  const EnergyReport({
    required this.days,
    required this.costCents,
    required this.change,
    required this.byRoom,
  });

  /// Summarises the last `range.days` days ending on [today] and compares them
  /// with the period before.
  factory EnergyReport.build(
    Iterable<EnergyDay> all,
    EnergyRange range,
    Tariff tariff,
    DateTime today,
  ) {
    final end = today.dateOnly;
    List<EnergyDay> between(int from, int to) => all.where((d) {
      final age = _daysBetween(d.date, end);
      return age >= from && age < to;
    }).toList()..sort((a, b) => a.date.compareTo(b.date));

    final current = between(0, range.days);
    final previous = totalKwh(between(range.days, range.days * 2));
    final byRoom = <String, double>{};
    for (final day in current) {
      day.byRoom.forEach(
        (room, kwh) => byRoom[room] = (byRoom[room] ?? 0) + kwh,
      );
    }
    return EnergyReport(
      days: current,
      costCents: current.fold(0, (sum, d) => sum + tariff.costCents(d)),
      change: previous == 0 ? null : totalKwh(current) / previous - 1,
      byRoom: byRoom,
    );
  }

  final List<EnergyDay> days;
  final int costCents;

  /// Relative change against the previous period; null without history.
  final double? change;
  final Map<String, double> byRoom;
}

int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Month-to-date spending with a straight-line forecast.
class BudgetForecast {
  const BudgetForecast({
    required this.spentCents,
    required this.projectedCents,
    required this.budgetCents,
  });

  factory BudgetForecast.build(
    Iterable<EnergyDay> all,
    Tariff tariff,
    int budgetCents,
    DateTime today,
  ) {
    final month = all.where(
      (d) => d.date.year == today.year && d.date.month == today.month,
    );
    final spent = month.fold<int>(0, (sum, d) => sum + tariff.costCents(d));
    final length = DateTime(today.year, today.month + 1, 0).day;
    final metered = month.map((d) => d.date.day).toSet().length;
    return BudgetForecast(
      spentCents: spent,
      projectedCents: metered == 0 ? 0 : (spent / metered * length).round(),
      budgetCents: budgetCents,
    );
  }

  final int spentCents;
  final int projectedCents;
  final int budgetCents;

  double get used => budgetCents == 0 ? 0 : spentCents / budgetCents;
  bool get willExceed => budgetCents > 0 && projectedCents > budgetCents;
}
