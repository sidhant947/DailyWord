import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../../../data/repositories/word_repository.dart';
import '../../../core/app_colors.dart';

class StatsDialog extends StatefulWidget {
  final WordRepository wordRepository;
  final bool initialIsDaily;
  final bool highContrast;
  final int? highlightGuessCount;

  const StatsDialog({
    super.key,
    required this.wordRepository,
    this.initialIsDaily = true,
    this.highContrast = false,
    this.highlightGuessCount,
  });

  @override
  State<StatsDialog> createState() => _StatsDialogState();
}

class _StatsDialogState extends State<StatsDialog> {
  late bool _isDaily;

  @override
  void initState() {
    super.initState();
    _isDaily = widget.initialIsDaily;
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.wordRepository.getStats(isDaily: _isDaily);
    final maxDist = stats.distribution.fold<int>(1, max);
    final highlightColor = AppColors.correctColor(highContrast: widget.highContrast);

    return Dialog(
      backgroundColor: AppColors.dialogBackground(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: AppColors.dividerColor(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 32),
                  Text(
                    'STATISTICS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: AppColors.text(context),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 20, color: AppColors.text(context)),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _modeTab('DAILY', _isDaily, () {
                      setState(() => _isDaily = true);
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _modeTab('RANDOM', !_isDaily, () {
                      setState(() => _isDaily = false);
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statTile('${stats.played}', 'Played'),
                  _statTile('${stats.winRate}%', 'Win %'),
                  if (_isDaily) ...[
                    _statTile('${stats.currentStreak}', 'Streak'),
                    _statTile('${stats.maxStreak}', 'Max'),
                  ] else
                    _statTile('${stats.won}', 'Won'),
                ],
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'GUESS DISTRIBUTION',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.absent,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...List.generate(6, (index) {
                final count = stats.distribution[index];
                final isHighlighted = widget.highlightGuessCount == index + 1 &&
                    _isDaily == widget.initialIsDaily;
                final fraction = count == 0 ? 0.08 : (count / maxDist).clamp(0.08, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: fraction,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            alignment: Alignment.centerRight,
                            decoration: BoxDecoration(
                              color: isHighlighted ? highlightColor : AppColors.absent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeTab(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.text(context) : Colors.transparent,
          border: Border.all(
            color: selected ? AppColors.text(context) : AppColors.dividerColor(context),
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            color: selected ? AppColors.background(context) : AppColors.text(context),
          ),
        ),
      ),
    );
  }

  Widget _statTile(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.text(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.absent,
          ),
        ),
      ],
    );
  }
}
