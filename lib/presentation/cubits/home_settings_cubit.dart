import 'dart:convert';

import 'package:homehub/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/climate.dart';
import '../../domain/energy.dart';

class HomeSettings extends Equatable {
  const HomeSettings({
    this.mode = HomeMode.home,
    this.unit = TemperatureUnit.celsius,
    this.currency = r'$',
    this.tariff = const Tariff(peak: 34, offPeak: 19),
    this.budgetCents = 8000,
    this.loadLimit = 2500,
    this.lockWhenArming = true,
    this.dismissed = const {},
  });

  final HomeMode mode;
  final TemperatureUnit unit;
  final String currency;
  final Tariff tariff;

  /// Monthly electricity budget.
  final int budgetCents;

  /// Watts above which a high-load alert appears.
  final int loadLimit;
  final bool lockWhenArming;

  /// Alert ids the user cleared.
  final Set<String> dismissed;

  String money(int cents) => Fmt.money(cents / 100, symbol: currency);

  HomeSettings copyWith({
    HomeMode? mode,
    TemperatureUnit? unit,
    String? currency,
    Tariff? tariff,
    int? budgetCents,
    int? loadLimit,
    bool? lockWhenArming,
    Set<String>? dismissed,
  }) => HomeSettings(
    mode: mode ?? this.mode,
    unit: unit ?? this.unit,
    currency: currency ?? this.currency,
    tariff: tariff ?? this.tariff,
    budgetCents: budgetCents ?? this.budgetCents,
    loadLimit: loadLimit ?? this.loadLimit,
    lockWhenArming: lockWhenArming ?? this.lockWhenArming,
    dismissed: dismissed ?? this.dismissed,
  );

  @override
  List<Object?> get props => [
    mode,
    unit,
    currency,
    tariff,
    budgetCents,
    loadLimit,
    lockWhenArming,
    dismissed,
  ];
}

/// Persisted home mode and product preferences.
class HomeSettingsCubit extends Cubit<HomeSettings> {
  HomeSettingsCubit(this._services) : super(_restore(_services));

  final AppServices _services;

  static String _key(AppServices s) => '${s.namespace}.home';

  static HomeSettings _restore(AppServices services) {
    final stored = services.preferences.getString(_key(services));
    if (stored == null) return const HomeSettings();
    final json = jsonDecode(stored) as Json;
    return HomeSettings(
      mode: HomeMode.values.byName(json['mode'] as String),
      unit: TemperatureUnit.values.byName(json['unit'] as String),
      currency: json['currency'] as String,
      tariff: Tariff(
        peak: json['peak'] as int,
        offPeak: json['offPeak'] as int,
      ),
      budgetCents: json['budgetCents'] as int,
      loadLimit: json['loadLimit'] as int,
      lockWhenArming: json['lockWhenArming'] as bool,
      dismissed: (json['dismissed'] as List<dynamic>).cast<String>().toSet(),
    );
  }

  void save(HomeSettings next) {
    _services.preferences.setString(
      _key(_services),
      jsonEncode({
        'mode': next.mode.name,
        'unit': next.unit.name,
        'currency': next.currency,
        'peak': next.tariff.peak,
        'offPeak': next.tariff.offPeak,
        'budgetCents': next.budgetCents,
        'loadLimit': next.loadLimit,
        'lockWhenArming': next.lockWhenArming,
        'dismissed': next.dismissed.toList(),
      }),
    );
    emit(next);
  }

  void dismiss(String alertId) =>
      save(state.copyWith(dismissed: {...state.dismissed, alertId}));

  void restore(String alertId) =>
      save(state.copyWith(dismissed: {...state.dismissed}..remove(alertId)));
}
