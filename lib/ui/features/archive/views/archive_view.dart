import 'package:material_ui/material_ui.dart';
import '../../../../data/repositories/word_repository.dart';
import '../../../../domain/models/game_mode.dart';
import '../../../core/app_colors.dart';
import '../../game/view_models/game_view_model.dart';
import '../../game/views/game_view.dart';

class ArchiveView extends StatefulWidget {
  final WordRepository wordRepository;
  final bool highContrast;

  const ArchiveView({
    super.key,
    required this.wordRepository,
    this.highContrast = false,
  });

  @override
  State<ArchiveView> createState() => _ArchiveViewState();
}

class _ArchiveViewState extends State<ArchiveView> {
  static final DateTime _epoch = DateTime.utc(2026, 11, 23);

  List<DateTime> _pastDates() {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (yesterday.isBefore(_epoch)) {
      return [];
    }
    final count = yesterday.difference(_epoch).inDays + 1;
    return List.generate(
      count,
      (i) => yesterday.subtract(Duration(days: i)),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final dates = _pastDates();
    final results = widget.wordRepository.getArchiveResults();
    final correctColor = AppColors.correctColor(highContrast: widget.highContrast);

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
            backgroundColor: AppColors.background(context),
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: AppColors.text(context)),
              onPressed: () => Navigator.pop(context),
            ),
            centerTitle: true,
            title: Text(
              'DAILY ARCHIVE',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: AppColors.text(context),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: dates.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No past daily puzzles yet.\nCheck back tomorrow!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.absent,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: dates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final date = dates[index];
                      final key = _formatDate(date);
                      final number = widget.wordRepository.getDailyNumber(date);
                      final entry = results[key];
                      final played = entry != null;
                      final won = entry?['won'] as bool? ?? false;
                      final guessesCount =
                          (entry?['guesses'] as List?)?.length ?? 0;

                      return InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GameView(
                                viewModel: GameViewModel(
                                  wordRepository: widget.wordRepository,
                                  mode: GameMode.archive,
                                  archiveDate: date,
                                ),
                                highContrast: widget.highContrast,
                              ),
                            ),
                          );
                          if (mounted) {
                            setState(() {});
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.dividerColor(context),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '#$number',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.text(context),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  key,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.absent,
                                  ),
                                ),
                              ),
                              if (played)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: won ? correctColor : AppColors.absent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    won ? '$guessesCount/6' : 'X/6',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppColors.text(context),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
