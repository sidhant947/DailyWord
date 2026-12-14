import 'package:material_ui/material_ui.dart';
import '../../../../data/repositories/word_repository.dart';
import '../../../../domain/models/game_mode.dart';
import '../../../../domain/models/letter_evaluation.dart';

class GameViewModel extends ChangeNotifier {
  final WordRepository wordRepository;
  final GameMode mode;
  final int wordLength;
  final DateTime? archiveDate;
  final String? customWord;

  late String _targetWord;
  final List<String> _guesses = [];
  final List<List<LetterEvaluation>> _evaluations = [];
  final Map<String, LetterEvaluation> _keyStatuses = {};
  String _currentInput = '';
  bool _isGameOver = false;
  bool _isGameWon = false;
  String? _toastMessage;
  int? _shakingRowIndex;
  int? _animatingRowIndex;

  GameViewModel({
    required this.wordRepository,
    required this.mode,
    int wordLength = 5,
    this.archiveDate,
    this.customWord,
  }) : wordLength = (mode == GameMode.daily || mode == GameMode.archive)
            ? 5
            : (customWord != null ? customWord.length : wordLength) {
    initializeGame();
  }

  String get targetWord => _targetWord;
  List<String> get guesses => List.unmodifiable(_guesses);
  List<List<LetterEvaluation>> get evaluations => List.unmodifiable(_evaluations);
  Map<String, LetterEvaluation> get keyStatuses => Map.unmodifiable(_keyStatuses);
  String get currentInput => _currentInput;
  bool get isGameOver => _isGameOver;
  bool get isGameWon => _isGameWon;
  String? get toastMessage => _toastMessage;
  int? get shakingRowIndex => _shakingRowIndex;
  int? get animatingRowIndex => _animatingRowIndex;
  int get dailyNumber => wordRepository.getDailyNumber(archiveDate);
  bool get hardMode => wordRepository.getHardMode();
  bool get hapticsEnabled => wordRepository.getHapticsEnabled();

  String _formatDate(DateTime date) {
    final utc = date.toUtc();
    return '${utc.year}-${utc.month.toString().padLeft(2, '0')}-${utc.day.toString().padLeft(2, '0')}';
  }

  void initializeGame() {
    _targetWord = wordRepository.getTargetWord(
      mode,
      date: archiveDate,
      length: wordLength,
      customWord: customWord,
    );
    _guesses.clear();
    _evaluations.clear();
    _keyStatuses.clear();
    _currentInput = '';
    _isGameOver = false;
    _isGameWon = false;
    _toastMessage = null;
    _shakingRowIndex = null;
    _animatingRowIndex = null;

    if (mode == GameMode.daily) {
      if (wordRepository.isDailyCompletedToday()) {
        _restoreGuesses(wordRepository.getTodayDailyGuesses());
        _isGameOver = true;
        _isGameWon = wordRepository.getTodayDailyWon();
        _toastMessage = _isGameWon ? 'Already solved today!' : 'Already played today!';
      } else {
        final progress = wordRepository.getTodayDailyProgress();
        if (progress.isNotEmpty) {
          _restoreGuesses(progress);
        }
      }
    } else if (mode == GameMode.archive && archiveDate != null) {
      final results = wordRepository.getArchiveResults();
      final key = _formatDate(archiveDate!);
      final entry = results[key];
      if (entry != null) {
        final saved = List<String>.from(entry['guesses'] as List);
        _restoreGuesses(saved);
        _isGameOver = true;
        _isGameWon = entry['won'] as bool? ?? false;
      }
    }

    notifyListeners();
  }

  void _restoreGuesses(List<String> savedGuesses) {
    for (final guess in savedGuesses) {
      if (guess.length != wordLength) {
        continue;
      }
      final eval = wordRepository.evaluateGuess(
        target: _targetWord,
        guess: guess,
      );
      _guesses.add(guess);
      _evaluations.add(eval);
      _updateKeyStatuses(guess, eval);
    }
  }

  void onKey(String key) {
    if (_isGameOver) {
      return;
    }

    if (key == 'ENTER') {
      submitGuess();
    } else if (key == 'BACKSPACE') {
      if (_currentInput.isNotEmpty) {
        _currentInput = _currentInput.substring(0, _currentInput.length - 1);
        notifyListeners();
      }
    } else {
      if (_currentInput.length < wordLength && RegExp(r'^[A-Z]$').hasMatch(key)) {
        _currentInput += key;
        notifyListeners();
      }
    }
  }

  String _ordinal(int n) {
    return switch (n) {
      1 => '1st',
      2 => '2nd',
      3 => '3rd',
      _ => '${n}th',
    };
  }

  String? _validateHardMode(String guess) {
    for (var r = 0; r < _guesses.length; r++) {
      final prevGuess = _guesses[r];
      final eval = _evaluations[r];
      final requiredCounts = <String, int>{};

      for (var i = 0; i < wordLength; i++) {
        if (eval[i] == LetterEvaluation.correct) {
          if (guess[i] != prevGuess[i]) {
            return '${_ordinal(i + 1)} letter must be ${prevGuess[i]}';
          }
        }
        if (eval[i] == LetterEvaluation.correct ||
            eval[i] == LetterEvaluation.present) {
          final ch = prevGuess[i];
          requiredCounts[ch] = (requiredCounts[ch] ?? 0) + 1;
        }
      }

      for (final entry in requiredCounts.entries) {
        final countInGuess = guess.split('').where((c) => c == entry.key).length;
        if (countInGuess < entry.value) {
          return 'Guess must contain ${entry.key}';
        }
      }
    }
    return null;
  }

  void submitGuess() {
    if (_currentInput.length < wordLength) {
      _triggerShake(_guesses.length);
      _showToast('Not enough letters');
      return;
    }

    if (!wordRepository.isValidGuess(_currentInput, length: wordLength)) {
      _triggerShake(_guesses.length);
      _showToast('Not in word list');
      return;
    }

    if (hardMode) {
      final hardError = _validateHardMode(_currentInput);
      if (hardError != null) {
        _triggerShake(_guesses.length);
        _showToast(hardError);
        return;
      }
    }

    final guess = _currentInput;
    final eval = wordRepository.evaluateGuess(
      target: _targetWord,
      guess: guess,
    );

    _guesses.add(guess);
    _evaluations.add(eval);
    _currentInput = '';
    _animatingRowIndex = _guesses.length - 1;
    _updateKeyStatuses(guess, eval);

    if (guess == _targetWord) {
      _isGameOver = true;
      _isGameWon = true;
      _recordCompletion(won: true);
      final phrases = [
        'Genius!',
        'Magnificent!',
        'Impressive!',
        'Splendid!',
        'Great!',
        'Phew!'
      ];
      _showToast(phrases[_guesses.length - 1]);
    } else if (_guesses.length == 6) {
      _isGameOver = true;
      _isGameWon = false;
      _recordCompletion(won: false);
      _showToast(_targetWord);
    } else if (mode == GameMode.daily) {
      wordRepository.saveDailyProgress(_guesses);
    }

    notifyListeners();
  }

  void _recordCompletion({required bool won}) {
    switch (mode) {
      case GameMode.daily:
        wordRepository.recordDailyGame(guesses: _guesses, won: won);
        break;
      case GameMode.random:
        wordRepository.recordRandomGame(guessCount: _guesses.length, won: won);
        break;
      case GameMode.archive:
        if (archiveDate != null) {
          wordRepository.recordArchiveGame(
            date: archiveDate!,
            guesses: _guesses,
            won: won,
          );
        }
        break;
      case GameMode.custom:
        break;
    }
  }

  void _updateKeyStatuses(String guess, List<LetterEvaluation> eval) {
    for (var i = 0; i < wordLength; i++) {
      final char = guess[i];
      final current = _keyStatuses[char];
      final newStatus = eval[i];

      if (current == LetterEvaluation.correct) {
        continue;
      }
      if (newStatus == LetterEvaluation.correct) {
        _keyStatuses[char] = LetterEvaluation.correct;
      } else if (newStatus == LetterEvaluation.present &&
          current != LetterEvaluation.correct) {
        _keyStatuses[char] = LetterEvaluation.present;
      } else if (newStatus == LetterEvaluation.absent && current == null) {
        _keyStatuses[char] = LetterEvaluation.absent;
      }
    }
  }

  void _triggerShake(int rowIndex) {
    _shakingRowIndex = rowIndex;
    notifyListeners();
  }

  void clearShake() {
    _shakingRowIndex = null;
    notifyListeners();
  }

  void clearAnimatingRow() {
    _animatingRowIndex = null;
  }

  void _showToast(String message) {
    _toastMessage = message;
    notifyListeners();
  }

  void clearToast() {
    _toastMessage = null;
    notifyListeners();
  }
}
