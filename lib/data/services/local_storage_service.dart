import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _keyStreak = 'dailyword_streak';
  static const String _keyMaxStreak = 'dailyword_max_streak';
  static const String _keyLastDailyDate = 'dailyword_last_daily_date';
  static const String _keyLastDailyGuesses = 'dailyword_last_daily_guesses';
  static const String _keyLastDailyWon = 'dailyword_last_daily_won';
  static const String _keyThemeMode = 'dailyword_theme_mode';
  static const String _keyDailyProgressDate = 'dailyword_progress_date';
  static const String _keyDailyProgressGuesses = 'dailyword_progress_guesses';
  static const String _keyHighContrast = 'dailyword_high_contrast';
  static const String _keyHardMode = 'dailyword_hard_mode';
  static const String _keyHapticsEnabled = 'dailyword_haptics_enabled';
  static const String _keyDailyPlayed = 'dailyword_daily_played';
  static const String _keyDailyWon = 'dailyword_daily_won';
  static const String _keyDailyDist = 'dailyword_daily_dist';
  static const String _keyRandomPlayed = 'dailyword_random_played';
  static const String _keyRandomWon = 'dailyword_random_won';
  static const String _keyRandomDist = 'dailyword_random_dist';
  static const String _keyArchiveResults = 'dailyword_archive_results';

  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static Future<LocalStorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStorageService(prefs);
  }

  int getStreak() {
    return _prefs.getInt(_keyStreak) ?? 0;
  }

  int getMaxStreak() {
    return _prefs.getInt(_keyMaxStreak) ?? 0;
  }

  String? getLastDailyDate() {
    return _prefs.getString(_keyLastDailyDate);
  }

  List<String> getLastDailyGuesses() {
    return _prefs.getStringList(_keyLastDailyGuesses) ?? [];
  }

  bool getLastDailyWon() {
    return _prefs.getBool(_keyLastDailyWon) ?? false;
  }

  String _formatDate(DateTime? date) {
    final targetDate = date?.toUtc() ?? DateTime.now().toUtc();
    return '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
  }

  bool isDailyCompletedToday([DateTime? date]) {
    return getLastDailyDate() == _formatDate(date);
  }

  Future<void> saveDailyProgress(String date, List<String> guesses) async {
    await _prefs.setString(_keyDailyProgressDate, date);
    await _prefs.setStringList(_keyDailyProgressGuesses, guesses);
  }

  List<String> getDailyProgressGuesses([DateTime? date]) {
    if (_prefs.getString(_keyDailyProgressDate) != _formatDate(date)) {
      return [];
    }
    return _prefs.getStringList(_keyDailyProgressGuesses) ?? [];
  }

  Future<void> clearDailyProgress() async {
    await _prefs.remove(_keyDailyProgressDate);
    await _prefs.remove(_keyDailyProgressGuesses);
  }

  Future<void> saveDailyGame({
    required String date,
    required List<String> guesses,
    required bool won,
    required int streak,
    required int maxStreak,
  }) async {
    await _prefs.setString(_keyLastDailyDate, date);
    await _prefs.setStringList(_keyLastDailyGuesses, guesses);
    await _prefs.setBool(_keyLastDailyWon, won);
    await _prefs.setInt(_keyStreak, streak);
    await _prefs.setInt(_keyMaxStreak, maxStreak);
    await clearDailyProgress();
  }

  Future<void> saveStreak(int streak) async {
    await _prefs.setInt(_keyStreak, streak);
  }

  String getThemeMode() {
    return _prefs.getString(_keyThemeMode) ?? 'system';
  }

  Future<void> saveThemeMode(String mode) async {
    await _prefs.setString(_keyThemeMode, mode);
  }

  bool getHighContrast() => _prefs.getBool(_keyHighContrast) ?? false;

  Future<void> saveHighContrast(bool value) async {
    await _prefs.setBool(_keyHighContrast, value);
  }

  bool getHardMode() => _prefs.getBool(_keyHardMode) ?? false;

  Future<void> saveHardMode(bool value) async {
    await _prefs.setBool(_keyHardMode, value);
  }

  bool getHapticsEnabled() => _prefs.getBool(_keyHapticsEnabled) ?? true;

  Future<void> saveHapticsEnabled(bool value) async {
    await _prefs.setBool(_keyHapticsEnabled, value);
  }

  int getGamesPlayed({required bool isDaily}) =>
      _prefs.getInt(isDaily ? _keyDailyPlayed : _keyRandomPlayed) ?? 0;

  int getGamesWon({required bool isDaily}) =>
      _prefs.getInt(isDaily ? _keyDailyWon : _keyRandomWon) ?? 0;

  List<int> getGuessDistribution({required bool isDaily}) {
    final key = isDaily ? _keyDailyDist : _keyRandomDist;
    final raw = _prefs.getStringList(key);
    if (raw == null || raw.length != 6) {
      return List<int>.filled(6, 0);
    }
    return raw.map((e) => int.tryParse(e) ?? 0).toList();
  }

  Future<void> recordGameStats({
    required bool isDaily,
    required bool won,
    required int guessCount,
  }) async {
    final playedKey = isDaily ? _keyDailyPlayed : _keyRandomPlayed;
    final wonKey = isDaily ? _keyDailyWon : _keyRandomWon;
    final distKey = isDaily ? _keyDailyDist : _keyRandomDist;

    await _prefs.setInt(playedKey, getGamesPlayed(isDaily: isDaily) + 1);
    if (won) {
      await _prefs.setInt(wonKey, getGamesWon(isDaily: isDaily) + 1);
      final dist = getGuessDistribution(isDaily: isDaily);
      if (guessCount >= 1 && guessCount <= 6) {
        dist[guessCount - 1] += 1;
      }
      await _prefs.setStringList(
        distKey,
        dist.map((e) => e.toString()).toList(),
      );
    }
  }

  Map<String, Map<String, dynamic>> getArchiveResults() {
    final raw = _prefs.getString(_keyArchiveResults);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
    );
  }

  Future<void> saveArchiveGame({
    required String date,
    required List<String> guesses,
    required bool won,
  }) async {
    final results = getArchiveResults();
    results[date] = {
      'guesses': guesses,
      'won': won,
    };
    await _prefs.setString(_keyArchiveResults, jsonEncode(results));
  }
}
