import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/repositories/word_repository.dart';
import '../../../../domain/models/game_mode.dart';
import '../../../core/app_colors.dart';
import '../../../core/theme_controller.dart';
import '../../archive/views/archive_view.dart';
import '../../game/view_models/game_view_model.dart';
import '../../game/views/game_view.dart';
import '../../how_to_play/views/how_to_play_view.dart';
import '../../settings/views/settings_view.dart';
import '../../stats/views/stats_dialog.dart';
import 'custom_challenge_dialog.dart';

class HomeView extends StatefulWidget {
  final WordRepository wordRepository;
  final ThemeController themeController;

  const HomeView({
    super.key,
    required this.wordRepository,
    required this.themeController,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _randomLength = 5;

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      await launchUrl(uri);
    }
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

  @override
  Widget build(BuildContext context) {
    final streak = widget.wordRepository.getStreak();
    final isDailySolved = widget.wordRepository.isDailyCompletedToday();
    final highContrast = widget.themeController.highContrast;
    final correctColor = AppColors.correctColor(highContrast: highContrast);
    final presentColor = AppColors.presentColor(highContrast: highContrast);

    return Scaffold(
      backgroundColor: AppColors.background(context),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: AppBar(
          backgroundColor: AppColors.background(context),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.star_outline_rounded,
              color: AppColors.text(context),
            ),
            tooltip: 'GitHub',
            onPressed: () => _launch('https://github.com/sidhant947/DailyWord'),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.bar_chart_rounded,
                color: AppColors.text(context),
              ),
              tooltip: 'Statistics',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => StatsDialog(
                    wordRepository: widget.wordRepository,
                    highContrast: highContrast,
                  ),
                );
              },
            ),
            IconButton(
              icon: Icon(
                Icons.favorite_outline_rounded,
                color: AppColors.text(context),
              ),
              tooltip: 'Ko-fi',
              onPressed: () => _launch('https://ko-fi.com/sidhant947'),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _miniTile('D', correctColor),
                      _miniTile('A', presentColor),
                      _miniTile('I', AppColors.absent),
                      _miniTile('L', correctColor),
                      _miniTile('Y', presentColor),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'DAILY WORD',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4.0,
                      color: AppColors.text(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '6 chances to guess the word.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.text(context).withValues(alpha: 0.7),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppColors.dividerColor(context),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 18,
                              color: presentColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$streak',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.text(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isDailySolved) ...[
                        const SizedBox(width: 8),
                        StreamBuilder<int>(
                          stream: Stream.periodic(
                            const Duration(seconds: 1),
                            (i) => i,
                          ),
                          builder: (context, _) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.dividerColor(context),
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _timeUntilNextDaily(),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.absent,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.text(context),
                        foregroundColor: AppColors.background(context),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GameView(
                              viewModel: GameViewModel(
                                wordRepository: widget.wordRepository,
                                mode: GameMode.daily,
                              ),
                              highContrast: highContrast,
                            ),
                          ),
                        );
                        if (mounted) {
                          setState(() {});
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isDailySolved) ...[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: correctColor,
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Text(
                            'DAILY CHALLENGE',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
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
                          height: 46,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text(context),
                              side: BorderSide(
                                color: AppColors.text(context),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: () async {
                              await widget.wordRepository
                                  .ensureWordsLoaded(_randomLength);
                              if (!context.mounted) {
                                return;
                              }
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => GameView(
                                    viewModel: GameViewModel(
                                      wordRepository: widget.wordRepository,
                                      mode: GameMode.random,
                                      wordLength: _randomLength,
                                    ),
                                    highContrast: highContrast,
                                  ),
                                ),
                              );
                              if (mounted) {
                                setState(() {});
                              }
                            },
                            child: const Text(
                              'RANDOM WORD',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _lengthChip(4),
                      const SizedBox(width: 4),
                      _lengthChip(5),
                      const SizedBox(width: 4),
                      _lengthChip(6),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text(context),
                              side: BorderSide(
                                color: AppColors.dividerColor(context),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: () async {
                              await widget.wordRepository
                                  .ensureWordsLoaded(_randomLength);
                              if (!context.mounted) {
                                return;
                              }
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ArchiveView(
                                    wordRepository: widget.wordRepository,
                                    highContrast: highContrast,
                                  ),
                                ),
                              );
                              if (mounted) {
                                setState(() {});
                              }
                            },
                            child: const Text(
                              'ARCHIVE',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text(context),
                              side: BorderSide(
                                color: AppColors.dividerColor(context),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => CustomChallengeDialog(
                                  wordRepository: widget.wordRepository,
                                  highContrast: highContrast,
                                ),
                              );
                            },
                            child: const Text(
                              'CUSTOM',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text(context),
                        side: BorderSide(
                          color: AppColors.dividerColor(context),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HowToPlayView(),
                          ),
                        );
                      },
                      child: const Text(
                        'HOW TO PLAY',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text(context),
                        side: BorderSide(
                          color: AppColors.dividerColor(context),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SettingsView(
                              themeController: widget.themeController,
                              wordRepository: widget.wordRepository,
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'SETTINGS',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lengthChip(int length) {
    final selected = _randomLength == length;
    return GestureDetector(
      onTap: () => setState(() => _randomLength = length),
      child: Container(
        width: 34,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.text(context) : Colors.transparent,
          border: Border.all(
            color: selected
                ? AppColors.text(context)
                : AppColors.dividerColor(context),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '$length',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: selected
                ? AppColors.background(context)
                : AppColors.text(context),
          ),
        ),
      ),
    );
  }

  Widget _miniTile(String char, Color color) {
    return Container(
      width: 38,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        char,
        style: const TextStyle(
          color: AppColors.textLight,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
