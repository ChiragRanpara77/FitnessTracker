import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything here reads/writes only to this phone's local SharedPreferences
/// storage. Nothing is ever sent to a server — there is no server in this app.
class LocalStorageService {
  static const _kUsername = 'profile_username';
  static const _kPin = 'profile_pin';
  static const _kGoal = 'profile_goal';
  static const _kGoalChosen = 'profile_goal_chosen';
  static const _kLanguage = 'app_language';
  static const _kHistory = 'workout_history';

  Future<bool> hasProfile() async {
    final p = await SharedPreferences.getInstance();
    return p.containsKey(_kUsername);
  }

  Future<void> createProfile(String username, String pin) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUsername, username);
    await p.setString(_kPin, pin);
  }

  Future<bool> checkPin(String pin) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kPin) == pin;
  }

  Future<String?> getUsername() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kUsername);
  }

  Future<void> setGoal(String goal) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kGoal, goal);
    await p.setBool(_kGoalChosen, true);
  }

  Future<String> getGoal() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kGoal) ?? 'general';
  }

  Future<bool> hasChosenGoal() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kGoalChosen) ?? false;
  }

  Future<void> setLanguage(String code) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLanguage, code);
  }

  Future<String> getLanguage() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kLanguage) ?? 'gu';
  }

  Future<void> addSession(Map<String, dynamic> session) async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_kHistory) ?? <String>[];
    list.add(jsonEncode(session));
    await p.setStringList(_kHistory, list);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_kHistory) ?? <String>[];
    return list.map((e) => jsonDecode(e) as Map<String, dynamic>).toList().reversed.toList();
  }

  /// Simple local stats computed from the stored history — no server call,
  /// just reading the same local history list.
  Future<Map<String, int>> getStats() async {
    final history = await getHistory();
    final totalSessions = history.length;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final Set<String> dayKeys = {};
    int thisWeek = 0;
    for (final item in history) {
      final dateStr = item['date'] as String? ?? '';
      if (dateStr.length < 10) continue;
      final dayKey = dateStr.substring(0, 10);
      dayKeys.add(dayKey);
      try {
        final d = DateTime.parse(dayKey);
        if (today.difference(d).inDays < 7) thisWeek++;
      } catch (_) {
        // skip unparseable dates rather than crash on bad data
      }
    }

    int streak = 0;
    var cursor = today;
    while (true) {
      final key =
          '${cursor.year.toString().padLeft(4, '0')}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}';
      if (dayKeys.contains(key)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return {
      'totalSessions': totalSessions,
      'thisWeek': thisWeek,
      'streak': streak,
    };
  }

  Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kUsername);
    await p.remove(_kPin);
    await p.remove(_kGoalChosen);
  }
}
