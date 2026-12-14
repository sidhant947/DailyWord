import '../../domain/models/game_mode.dart';
import '../../domain/models/letter_evaluation.dart';
import '../services/local_storage_service.dart';
import '../services/word_service.dart';

class GameStats {
  final int played;
  final int won;
  final int currentStreak;
  final int maxStreak;
  final List<int> distribution;

  const GameStats({
    required this.played,
    required this.won,
    required this.currentStreak,
    required this.maxStreak,
    required this.distribution,
  });

  int get winRate => played == 0 ? 0 : ((won / played) * 100).round();
}

abstract class WordRepository {
  Future<void> ensureWordsLoaded(int length);
  String getTargetWord(GameMode mode, {DateTime? date, int length = 5, String? customWord});
  int getDailyNumber([DateTime? date]);
  bool isValidGuess(String word, {int? length});
  List<LetterEvaluation> evaluateGuess({
    required String target,
    required String guess,
  });
  int getStreak();
  int getMaxStreak();
  bool isDailyCompletedToday([DateTime? date]);
  List<String> getTodayDailyGuesses([DateTime? date]);
  List<String> getTodayDailyProgress([DateTime? date]);
  bool getTodayDailyWon([DateTime? date]);
  Future<void> saveDailyProgress(List<String> guesses, [DateTime? date]);
  Future<void> recordDailyGame({
    required List<String> guesses,
    required bool won,
    DateTime? date,
  });
  Future<void> recordRandomGame({
    required int guessCount,
    required bool won,
  });
  GameStats getStats({required bool isDaily});
  Map<String, Map<String, dynamic>> getArchiveResults();
  Future<void> recordArchiveGame({
    required DateTime date,
    required List<String> guesses,
    required bool won,
  });
  bool getHardMode();
  Future<void> setHardMode(bool value);
  bool getHapticsEnabled();
  Future<void> setHapticsEnabled(bool value);
}

class WordRepositoryImpl implements WordRepository {
  final WordService _wordService;
  final LocalStorageService _storage;

  WordRepositoryImpl({
    WordService? wordService,
    required LocalStorageService storageService,
  })  : _wordService = wordService ?? WordService(),
        _storage = storageService;

  String _formatDate(DateTime? date) {
    final targetDate = date?.toUtc() ?? DateTime.now().toUtc();
    return '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<void> ensureWordsLoaded(int length) {
    return _wordService.ensureLoaded(length);
  }

  @override
  String getTargetWord(GameMode mode, {DateTime? date, int length = 5, String? customWord}) {
    return switch (mode) {
      GameMode.daily || GameMode.archive => _wordService.getDailyWord(date),
      GameMode.random => _wordService.getRandomWord(length: length),
      GameMode.custom => (customWord ?? _wordService.getRandomWord(length: length)).toUpperCase(),
    };
  }

  @override
  int getDailyNumber([DateTime? date]) {
    return _wordService.getDailyNumber(date);
  }

  @override
  bool isValidGuess(String word, {int? length}) {
    return _wordService.isValidWord(word, length: length);
  }

  @override
  int getStreak() {
    final streak = _storage.getStreak();
    final lastDateStr = _storage.getLastDailyDate();
    if (lastDateStr == null || streak == 0) {
      return 0;
    }
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final parts = lastDateStr.split('-').map(int.parse).toList();
    final lastDate = DateTime.utc(parts[0], parts[1], parts[2]);
    final diff = today.difference(lastDate).inDays;
    if (diff > 1) {
      return 0;
    }
    return streak;
  }

  @override
  int getMaxStreak() {
    return _storage.getMaxStreak();
  }

  @override
  bool isDailyCompletedToday([DateTime? date]) {
    return _storage.isDailyCompletedToday(date);
  }

  @override
  List<String> getTodayDailyGuesses([DateTime? date]) {
    if (!isDailyCompletedToday(date)) {
      return [];
    }
    return _storage.getLastDailyGuesses();
  }

  @override
  List<String> getTodayDailyProgress([DateTime? date]) {
    return _storage.getDailyProgressGuesses(date);
  }

  @override
  bool getTodayDailyWon([DateTime? date]) {
    if (!isDailyCompletedToday(date)) {
      return false;
    }
    return _storage.getLastDailyWon();
  }

  @override
  Future<void> saveDailyProgress(List<String> guesses, [DateTime? date]) async {
    await _storage.saveDailyProgress(_formatDate(date), guesses);
  }

  @override
  Future<void> recordDailyGame({
    required List<String> guesses,
    required bool won,
    DateTime? date,
  }) async {
    final targetDate = date?.toUtc() ?? DateTime.now().toUtc();
    final today = DateTime.utc(targetDate.year, targetDate.month, targetDate.day);
    final dateStr = _formatDate(today);

    final lastDateStr = _storage.getLastDailyDate();
    int currentStreak = _storage.getStreak();
    int maxStreak = _storage.getMaxStreak();

    if (won) {
      if (lastDateStr != null) {
        final parts = lastDateStr.split('-').map(int.parse).toList();
        final lastDate = DateTime.utc(parts[0], parts[1], parts[2]);
        final diff = today.difference(lastDate).inDays;
        if (diff == 0) {
          return;
        } else if (diff == 1) {
          currentStreak += 1;
        } else {
          currentStreak = 1;
        }
      } else {
        currentStreak = 1;
      }
      if (currentStreak > maxStreak) {
        maxStreak = currentStreak;
      }
    } else {
      currentStreak = 0;
    }

    await _storage.saveDailyGame(
      date: dateStr,
      guesses: guesses,
      won: won,
      streak: currentStreak,
      maxStreak: maxStreak,
    );
    await _storage.recordGameStats(
      isDaily: true,
      won: won,
      guessCount: guesses.length,
    );
  }

  @override
  Future<void> recordRandomGame({
    required int guessCount,
    required bool won,
  }) async {
    await _storage.recordGameStats(
      isDaily: false,
      won: won,
      guessCount: guessCount,
    );
  }

  @override
  GameStats getStats({required bool isDaily}) {
    return GameStats(
      played: _storage.getGamesPlayed(isDaily: isDaily),
      won: _storage.getGamesWon(isDaily: isDaily),
      currentStreak: isDaily ? getStreak() : 0,
      maxStreak: isDaily ? getMaxStreak() : 0,
      distribution: _storage.getGuessDistribution(isDaily: isDaily),
    );
  }

  @override
  Map<String, Map<String, dynamic>> getArchiveResults() {
    return _storage.getArchiveResults();
  }

  @override
  Future<void> recordArchiveGame({
    required DateTime date,
    required List<String> guesses,
    required bool won,
  }) async {
    await _storage.saveArchiveGame(
      date: _formatDate(date),
      guesses: guesses,
      won: won,
    );
  }

  @override
  bool getHardMode() => _storage.getHardMode();

  @override
  Future<void> setHardMode(bool value) => _storage.saveHardMode(value);

  @override
  bool getHapticsEnabled() => _storage.getHapticsEnabled();

  @override
  Future<void> setHapticsEnabled(bool value) => _storage.saveHapticsEnabled(value);

  @override
  List<LetterEvaluation> evaluateGuess({
    required String target,
    required String guess,
  }) {
    final len = target.length;
    final result = List<LetterEvaluation>.filled(len, LetterEvaluation.absent);
    final targetCounts = <String, int>{};

    for (var i = 0; i < len; i++) {
      final char = target[i];
      targetCounts[char] = (targetCounts[char] ?? 0) + 1;
    }

    for (var i = 0; i < len; i++) {
      if (guess[i] == target[i]) {
        result[i] = LetterEvaluation.correct;
        targetCounts[guess[i]] = targetCounts[guess[i]]! - 1;
      }
    }

    for (var i = 0; i < len; i++) {
      if (result[i] == LetterEvaluation.correct) {
        continue;
      }
      final char = guess[i];
      if ((targetCounts[char] ?? 0) > 0) {
        result[i] = LetterEvaluation.present;
        targetCounts[char] = targetCounts[char]! - 1;
      } else {
        result[i] = LetterEvaluation.absent;
      }
    }

    return result;
  }
}
