import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Private, device-local daily worship progress.
///
/// No account identifier, prayer history, or devotional activity is sent to a
/// remote service. A future sync feature must be explicitly enabled by the user.
class IslamicCompanionState {
  const IslamicCompanionState({
    required this.prayers,
    required this.dhikrCount,
    required this.quranPages,
  });

  factory IslamicCompanionState.empty() => const IslamicCompanionState(
        prayers: {
          'الفجر': false,
          'الظهر': false,
          'العصر': false,
          'المغرب': false,
          'العشاء': false,
        },
        dhikrCount: 0,
        quranPages: 0,
      );

  factory IslamicCompanionState.fromJson(Map<String, dynamic> json) {
    final defaults = IslamicCompanionState.empty();
    final rawPrayers = json['prayers'];
    final prayers = <String, bool>{};
    for (final name in defaults.prayers.keys) {
      prayers[name] = rawPrayers is Map && rawPrayers[name] == true;
    }
    return IslamicCompanionState(
      prayers: Map.unmodifiable(prayers),
      dhikrCount: _nonNegativeInt(json['dhikrCount']),
      quranPages: _nonNegativeInt(json['quranPages']),
    );
  }

  final Map<String, bool> prayers;
  final int dhikrCount;
  final int quranPages;

  int get completedPrayers => prayers.values.where((done) => done).length;

  IslamicCompanionState copyWith({
    Map<String, bool>? prayers,
    int? dhikrCount,
    int? quranPages,
  }) {
    return IslamicCompanionState(
      prayers: Map.unmodifiable(prayers ?? this.prayers),
      dhikrCount: dhikrCount ?? this.dhikrCount,
      quranPages: quranPages ?? this.quranPages,
    );
  }

  Map<String, dynamic> toJson() => {
        'prayers': prayers,
        'dhikrCount': dhikrCount,
        'quranPages': quranPages,
      };

  static int _nonNegativeInt(Object? value) =>
      value is int && value > 0 ? value : 0;
}

/// Local-first storage for the Islamic Companion daily dashboard.
class IslamicCompanionService {
  const IslamicCompanionService();

  static const _keyPrefix = 'islamic_companion.daily.v1.';

  String _keyFor(DateTime date) {
    final day = date.toLocal();
    final month = day.month.toString().padLeft(2, '0');
    final datePart = day.day.toString().padLeft(2, '0');
    return '$_keyPrefix${day.year}-$month-$datePart';
  }

  Future<IslamicCompanionState> loadToday({DateTime? date}) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_keyFor(date ?? DateTime.now()));
    if (encoded == null) return IslamicCompanionState.empty();

    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic>) {
        return IslamicCompanionState.empty();
      }
      return IslamicCompanionState.fromJson(decoded);
    } on FormatException {
      return IslamicCompanionState.empty();
    }
  }

  Future<int> getCurrentStreak({DateTime? today}) async {
    final preferences = await SharedPreferences.getInstance();
    final now = (today ?? DateTime.now()).toLocal();
    DateTime cursor = DateTime(now.year, now.month, now.day);

    bool hasActivity(DateTime date) {
      final encoded = preferences.getString(_keyFor(date));
      if (encoded == null) return false;
      try {
        final decoded = jsonDecode(encoded);
        if (decoded is! Map<String, dynamic>) return false;
        final state = IslamicCompanionState.fromJson(decoded);
        return state.completedPrayers > 0 ||
            state.dhikrCount > 0 ||
            state.quranPages > 0;
      } on FormatException {
        return false;
      }
    }

    // If today has not started yet, continue counting from yesterday.
    if (!hasActivity(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while (hasActivity(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> saveToday(
    IslamicCompanionState state, {
    DateTime? date,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _keyFor(date ?? DateTime.now()),
      jsonEncode(state.toJson()),
    );
  }
}
