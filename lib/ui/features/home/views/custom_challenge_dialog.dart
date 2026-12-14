import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../data/repositories/word_repository.dart';
import '../../../../domain/models/game_mode.dart';
import '../../../core/app_colors.dart';
import '../../game/view_models/game_view_model.dart';
import '../../game/views/game_view.dart';

class CustomChallengeDialog extends StatefulWidget {
  final WordRepository wordRepository;
  final bool highContrast;

  const CustomChallengeDialog({
    super.key,
    required this.wordRepository,
    this.highContrast = false,
  });

  static String encodeWord(String word) {
    final upper = word.trim().toUpperCase();
    final bytes = utf8.encode(upper).map((b) => b ^ 0x5A).toList();
    return 'DW-${base64UrlEncode(bytes)}';
  }

  static String? decodeWord(String code) {
    final trimmed = code.trim();
    if (!trimmed.startsWith('DW-')) {
      return null;
    }
    try {
      final raw = base64Url.decode(trimmed.substring(3));
      final decoded = utf8.decode(raw.map((b) => b ^ 0x5A).toList());
      if (RegExp(r'^[A-Z]{4,6}$').hasMatch(decoded)) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  State<CustomChallengeDialog> createState() => _CustomChallengeDialogState();
}

class _CustomChallengeDialogState extends State<CustomChallengeDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isCreate = true;
  String? _errorText;
  String? _generatedCode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onCreate() async {
    final word = _controller.text.trim().toUpperCase();
    if (word.length < 4 || word.length > 6 || !RegExp(r'^[A-Z]+$').hasMatch(word)) {
      setState(() => _errorText = 'Enter a 4, 5, or 6-letter word');
      return;
    }
    await widget.wordRepository.ensureWordsLoaded(word.length);
    if (!mounted) {
      return;
    }
    if (!widget.wordRepository.isValidGuess(word, length: word.length)) {
      setState(() => _errorText = 'Word not found in dictionary');
      return;
    }
    final code = CustomChallengeDialog.encodeWord(word);
    Clipboard.setData(ClipboardData(text: code));
    setState(() {
      _errorText = null;
      _generatedCode = code;
    });
  }

  Future<void> _onPlay() async {
    final decoded = CustomChallengeDialog.decodeWord(_controller.text);
    if (decoded == null) {
      setState(() => _errorText = 'Invalid challenge code');
      return;
    }
    await widget.wordRepository.ensureWordsLoaded(decoded.length);
    if (!mounted) {
      return;
    }
    if (!widget.wordRepository.isValidGuess(decoded, length: decoded.length)) {
      setState(() => _errorText = 'Invalid challenge code');
      return;
    }
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GameView(
          viewModel: GameViewModel(
            wordRepository: widget.wordRepository,
            mode: GameMode.custom,
            wordLength: decoded.length,
            customWord: decoded,
          ),
          highContrast: widget.highContrast,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.correctColor(highContrast: widget.highContrast);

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
                    'CUSTOM WORD',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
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
                    child: _tab('CREATE', _isCreate, () {
                      setState(() {
                        _isCreate = true;
                        _errorText = null;
                        _generatedCode = null;
                        _controller.clear();
                      });
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _tab('PLAY CODE', !_isCreate, () {
                      setState(() {
                        _isCreate = false;
                        _errorText = null;
                        _generatedCode = null;
                        _controller.clear();
                      });
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                textCapitalization: _isCreate
                    ? TextCapitalization.characters
                    : TextCapitalization.none,
                style: TextStyle(
                  color: AppColors.text(context),
                  fontWeight: FontWeight.bold,
                  letterSpacing: _isCreate ? 2.0 : 0.5,
                ),
                decoration: InputDecoration(
                  hintText: _isCreate ? '4-6 letter word (e.g. CRANE)' : 'Paste DW-... code',
                  hintStyle: TextStyle(color: AppColors.absent, fontSize: 13),
                  errorText: _errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              if (_generatedCode != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.keyBackgroundColor(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _generatedCode!,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.text(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Copied to clipboard!',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: AppColors.textLight,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onPressed: _isCreate ? _onCreate : _onPlay,
                  child: Text(
                    _isCreate ? 'GENERATE & COPY CODE' : 'START CHALLENGE',
                    style: const TextStyle(
                      fontSize: 13,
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
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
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
}
