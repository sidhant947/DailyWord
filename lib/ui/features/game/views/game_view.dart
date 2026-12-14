import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../domain/models/game_mode.dart';
import '../../../../domain/models/letter_evaluation.dart';
import '../../../core/app_colors.dart';
import '../../stats/views/stats_dialog.dart';
import '../view_models/game_view_model.dart';

class GameView extends StatefulWidget {
  final GameViewModel viewModel;
  final bool highContrast;

  const GameView({
    super.key,
    required this.viewModel,
    this.highContrast = false,
  });

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> with TickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode();
  late AnimationController _shakeController;
  late AnimationController _flipController;
  bool _dialogShown = false;
  int? _flippingRowIndex;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    widget.viewModel.addListener(_onViewModelUpdate);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelUpdate);
    _shakeController.dispose();
    _flipController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onViewModelUpdate() {
    if (widget.viewModel.shakingRowIndex != null &&
        !_shakeController.isAnimating) {
      if (widget.viewModel.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      _shakeController.forward(from: 0.0).then((_) {
        widget.viewModel.clearShake();
      });
    }

    if (widget.viewModel.animatingRowIndex != null) {
      _flippingRowIndex = widget.viewModel.animatingRowIndex;
      widget.viewModel.clearAnimatingRow();
      _flipController.forward(from: 0.0).then((_) {
        if (mounted) {
          setState(() => _flippingRowIndex = null);
        }
      });
    }

    if (widget.viewModel.toastMessage != null) {
      final message = widget.viewModel.toastMessage;
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted && widget.viewModel.toastMessage == message) {
          widget.viewModel.clearToast();
        }
      });
    }

    if (widget.viewModel.isGameOver && !_dialogShown) {
      _dialogShown = true;
      if (widget.viewModel.isGameWon && widget.viewModel.hapticsEnabled) {
        HapticFeedback.heavyImpact();
      }
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted) {
          _showGameOverDialog();
        }
      });
    }
  }

  String _generateShareText() {
    final buffer = StringBuffer();
    final vm = widget.viewModel;
    final hardSuffix = vm.hardMode ? '*' : '';
    final title = switch (vm.mode) {
      GameMode.daily => 'Daily Word #${vm.dailyNumber}',
      GameMode.archive => 'Daily Word #${vm.dailyNumber} (Archive)',
      GameMode.random => vm.wordLength == 5
          ? 'Daily Word (Random)'
          : 'Daily Word (${vm.wordLength}-Letter Random)',
      GameMode.custom => 'Daily Word (Custom)',
    };
    final score = vm.isGameWon ? '${vm.guesses.length}/6' : 'X/6';
    buffer.writeln('$title $score$hardSuffix\n');

    final correctEmoji = widget.highContrast ? '🟧' : '🟩';
    final presentEmoji = widget.highContrast ? '🟦' : '🟨';

    for (final row in vm.evaluations) {
      for (final eval in row) {
        switch (eval) {
          case LetterEvaluation.correct:
            buffer.write(correctEmoji);
            break;
          case LetterEvaluation.present:
            buffer.write(presentEmoji);
            break;
          case LetterEvaluation.absent:
            buffer.write('⬛');
            break;
        }
      }
      buffer.writeln();
    }
    buffer.writeln();
    buffer.writeln('Get Daily Word on F-Droid:');
    buffer.write('https://f-droid.org/packages/com.sidhant.dailyword/');
    return buffer.toString().trimRight();
  }

  String _timeUntilNextDaily() {
    final now = DateTime.now().toUtc();
    final nextMidnight = DateTime.utc(now.year, now.month, now.day + 1);
    final diff = nextMidnight.difference(now);
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _lookupWord(String word) async {
    final uri = Uri.parse('https://en.wiktionary.org/wiki/${word.toLowerCase()}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      await launchUrl(uri);
    }
  }

  void _showGameOverDialog() {
    final vm = widget.viewModel;
    final correctColor = AppColors.correctColor(highContrast: widget.highContrast);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.dialogBackground(dialogContext),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: AppColors.dividerColor(dialogContext)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      vm.isGameWon ? 'CONGRATULATIONS' : 'GAME OVER',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        color: AppColors.text(dialogContext),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    vm.isGameWon
                        ? 'You solved the word in ${vm.guesses.length}/6 tries!'
                        : 'The word was ${vm.targetWord}.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.text(dialogContext),
                    ),
                  ),
                  if (vm.mode == GameMode.daily) ...[
                    const SizedBox(height: 12),
                    StreamBuilder<int>(
                      stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
                      builder: (context, _) {
                        return Text(
                          'Next Daily in ${_timeUntilNextDaily()}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppColors.absent,
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: correctColor,
                        foregroundColor: AppColors.textLight,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onPressed: () async {
                        final text = _generateShareText();
                        await Clipboard.setData(ClipboardData(text: text));
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Copied result to clipboard!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textLight,
                                ),
                              ),
                              backgroundColor: AppColors.text(dialogContext),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        }
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.share_rounded, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'SHARE RESULT',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text(dialogContext),
                              side: BorderSide(
                                color: AppColors.dividerColor(dialogContext),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: () => _lookupWord(vm.targetWord),
                            child: const Text(
                              'DEFINE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (vm.mode == GameMode.daily || vm.mode == GameMode.random) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.text(dialogContext),
                                side: BorderSide(
                                  color: AppColors.dividerColor(dialogContext),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              onPressed: () {
                                showDialog(
                                  context: dialogContext,
                                  builder: (_) => StatsDialog(
                                    wordRepository: vm.wordRepository,
                                    initialIsDaily: vm.mode == GameMode.daily,
                                    highContrast: widget.highContrast,
                                    highlightGuessCount:
                                        vm.isGameWon ? vm.guesses.length : null,
                                  ),
                                );
                              },
                              child: const Text(
                                'STATS',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (vm.mode == GameMode.random) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text(dialogContext),
                          side: BorderSide(color: AppColors.text(dialogContext)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: () {
                          _dialogShown = false;
                          Navigator.pop(dialogContext);
                          vm.initializeGame();
                        },
                        child: const Text(
                          'PLAY AGAIN',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text(dialogContext),
                        side: BorderSide(
                          color: AppColors.dividerColor(dialogContext),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'MAIN MENU',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.enter) {
        _onKeyTap('ENTER');
      } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
        _onKeyTap('BACKSPACE');
      } else {
        final char = event.character?.toUpperCase();
        if (char != null && RegExp(r'^[A-Z]$').hasMatch(char)) {
          _onKeyTap(char);
        }
      }
    }
  }

  void _onKeyTap(String key) {
    if (widget.viewModel.hapticsEnabled && !widget.viewModel.isGameOver) {
      HapticFeedback.lightImpact();
    }
    widget.viewModel.onKey(key);
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          final title = switch (vm.mode) {
            GameMode.daily => 'Daily Challange',
            GameMode.random =>
              vm.wordLength == 5 ? 'Random' : 'Random (${vm.wordLength})',
            GameMode.archive => 'Archive #${vm.dailyNumber}',
            GameMode.custom => 'Custom (${vm.wordLength})',
          };

          return Scaffold(
            backgroundColor: AppColors.background(context),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.dividerColor(context),
                      width: 1,
                    ),
                  ),
                ),
                child: AppBar(
                  leading: IconButton(
                    icon: Icon(Icons.arrow_back, color: AppColors.text(context)),
                    onPressed: () => Navigator.pop(context),
                  ),
                  centerTitle: true,
                  title: Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: AppColors.text(context),
                    ),
                  ),
                  actions: [
                    if (vm.mode == GameMode.random)
                      IconButton(
                        icon: Icon(Icons.refresh, color: AppColors.text(context)),
                        tooltip: 'New Word',
                        onPressed: () {
                          _dialogShown = false;
                          vm.initializeGame();
                        },
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
            body: SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 12),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: vm.wordLength / 6,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: vm.wordLength == 6 ? 400 : 350,
                                maxHeight: 420,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(6, (rowIndex) {
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 2.5,
                                        ),
                                        child: _buildRow(rowIndex),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildKeyboard(),
                      const SizedBox(height: 12),
                    ],
                  ),
                  if (vm.toastMessage != null)
                    Positioned(
                      top: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.text(context),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            vm.toastMessage!,
                            style: TextStyle(
                              color: AppColors.background(context),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRow(int rowIndex) {
    Widget rowContent;
    final vm = widget.viewModel;
    final len = vm.wordLength;
    final guesses = vm.guesses;
    final evaluations = vm.evaluations;
    final currentInput = vm.currentInput;

    if (rowIndex < guesses.length) {
      final guess = guesses[rowIndex];
      final eval = evaluations[rowIndex];
      final isFlipping = _flippingRowIndex == rowIndex;
      rowContent = Row(
        children: List.generate(len, (colIndex) {
          if (isFlipping) {
            return Expanded(
              child: AnimatedBuilder(
                animation: _flipController,
                builder: (context, _) {
                  final start = (colIndex * 0.12).clamp(0.0, 0.5);
                  final end = (start + 0.45).clamp(0.0, 1.0);
                  final t = ((_flipController.value - start) / (end - start))
                      .clamp(0.0, 1.0);
                  final angle = t * pi;
                  final showEval = t >= 0.5;
                  final displayAngle = showEval ? pi - angle : angle;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateX(displayAngle),
                    child: _buildTile(
                      char: guess[colIndex],
                      evaluation: showEval ? eval[colIndex] : null,
                      wordLength: len,
                    ),
                  );
                },
              ),
            );
          }
          return Expanded(
            child: _buildTile(
              char: guess[colIndex],
              evaluation: eval[colIndex],
              wordLength: len,
            ),
          );
        }),
      );
    } else if (rowIndex == guesses.length) {
      rowContent = Row(
        children: List.generate(len, (colIndex) {
          final char = colIndex < currentInput.length ? currentInput[colIndex] : '';
          return Expanded(
            child: TweenAnimationBuilder<double>(
              key: ValueKey('r${rowIndex}_c${colIndex}_$char'),
              tween: Tween(begin: char.isEmpty ? 1.0 : 0.9, end: 1.0),
              duration: const Duration(milliseconds: 110),
              builder: (context, scale, child) {
                return Transform.scale(scale: scale, child: child);
              },
              child: _buildTile(
                char: char,
                isCurrentRow: true,
                wordLength: len,
              ),
            ),
          );
        }),
      );
    } else {
      rowContent = Row(
        children: List.generate(len, (colIndex) {
          return Expanded(
            child: _buildTile(char: '', wordLength: len),
          );
        }),
      );
    }

    if (vm.shakingRowIndex == rowIndex) {
      return AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          final sine = sin(_shakeController.value * 3 * pi);
          return Transform.translate(
            offset: Offset(sine * 8, 0),
            child: child,
          );
        },
        child: rowContent,
      );
    }

    return rowContent;
  }

  Widget _buildTile({
    required String char,
    LetterEvaluation? evaluation,
    bool isCurrentRow = false,
    int wordLength = 5,
  }) {
    Color backgroundColor = AppColors.background(context);
    Color borderColor = AppColors.emptyBorderColor(context);
    Color textColor = AppColors.text(context);

    if (evaluation != null) {
      textColor = AppColors.textLight;
      switch (evaluation) {
        case LetterEvaluation.correct:
          final c = AppColors.correctColor(highContrast: widget.highContrast);
          backgroundColor = c;
          borderColor = c;
          break;
        case LetterEvaluation.present:
          final c = AppColors.presentColor(highContrast: widget.highContrast);
          backgroundColor = c;
          borderColor = c;
          break;
        case LetterEvaluation.absent:
          backgroundColor = AppColors.absent;
          borderColor = AppColors.absent;
          break;
      }
    } else if (char.isNotEmpty) {
      borderColor = AppColors.activeBorderColor(context);
    }

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: borderColor, width: 2),
          borderRadius: BorderRadius.circular(2),
        ),
        alignment: Alignment.center,
        child: Text(
          char,
          style: TextStyle(
            fontSize: wordLength == 6 ? 22 : 26,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyboard() {
    const row1 = ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'];
    const row2 = ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'];
    const row3 = ['ENTER', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'BACKSPACE'];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            _buildKeyboardRow(row1),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _buildKeyboardRow(row2),
            ),
            const SizedBox(height: 6),
            _buildKeyboardRow(row3),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyboardRow(List<String> keys) {
    return Row(
      children: keys.map((key) {
        final isSpecial = key == 'ENTER' || key == 'BACKSPACE';
        final flex = isSpecial ? 3 : 2;

        Color backgroundColor = AppColors.keyBackgroundColor(context);
        Color textColor = AppColors.text(context);

        final status = widget.viewModel.keyStatuses[key];
        if (status != null) {
          textColor = AppColors.textLight;
          switch (status) {
            case LetterEvaluation.correct:
              backgroundColor =
                  AppColors.correctColor(highContrast: widget.highContrast);
              break;
            case LetterEvaluation.present:
              backgroundColor =
                  AppColors.presentColor(highContrast: widget.highContrast);
              break;
            case LetterEvaluation.absent:
              backgroundColor = AppColors.absent;
              break;
          }
        }

        Widget child;
        if (key == 'BACKSPACE') {
          child = Icon(
            Icons.backspace_outlined,
            size: 19,
            color: textColor,
          );
        } else {
          child = Text(
            key,
            style: TextStyle(
              fontSize: key == 'ENTER' ? 12 : 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          );
        }

        return Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: SizedBox(
              height: 54,
              child: Material(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => _onKeyTap(key),
                  child: Center(child: child),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
