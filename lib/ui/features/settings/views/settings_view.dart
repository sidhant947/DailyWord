import 'package:material_ui/material_ui.dart';
import '../../../../data/repositories/word_repository.dart';
import '../../../core/app_colors.dart';
import '../../../core/theme_controller.dart';

class SettingsView extends StatefulWidget {
  final ThemeController themeController;
  final WordRepository? wordRepository;

  const SettingsView({
    super.key,
    required this.themeController,
    this.wordRepository,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  Widget build(BuildContext context) {
    final repo = widget.wordRepository;
    final accent = AppColors.correctColor(
      highContrast: widget.themeController.highContrast,
    );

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
              icon: Icon(
                Icons.arrow_back,
                color: AppColors.text(context),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            centerTitle: true,
            title: Text(
              'SETTINGS',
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
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              children: [
                Text(
                  'THEME',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppColors.absent,
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: widget.themeController,
                  builder: (context, _) {
                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.dividerColor(context),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          _buildThemeOption(
                            context: context,
                            title: 'Follow System',
                            subtitle: 'Match device light or dark mode',
                            icon: Icons.brightness_auto_outlined,
                            mode: ThemeMode.system,
                            isSelected:
                                widget.themeController.themeMode == ThemeMode.system,
                            accent: accent,
                            showDivider: true,
                          ),
                          _buildThemeOption(
                            context: context,
                            title: 'Light Mode',
                            subtitle: 'Classic white background',
                            icon: Icons.light_mode_outlined,
                            mode: ThemeMode.light,
                            isSelected:
                                widget.themeController.themeMode == ThemeMode.light,
                            accent: accent,
                            showDivider: true,
                          ),
                          _buildThemeOption(
                            context: context,
                            title: 'Dark Mode',
                            subtitle: 'Dark surface for night play',
                            icon: Icons.dark_mode_outlined,
                            mode: ThemeMode.dark,
                            isSelected:
                                widget.themeController.themeMode == ThemeMode.dark,
                            accent: accent,
                            showDivider: false,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'GAMEPLAY & ACCESSIBILITY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppColors.absent,
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: widget.themeController,
                  builder: (context, _) {
                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.dividerColor(context),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          _buildSwitchOption(
                            context: context,
                            title: 'High Contrast Mode',
                            subtitle: 'Colorblind-friendly orange and blue tiles',
                            icon: Icons.contrast_rounded,
                            value: widget.themeController.highContrast,
                            accent: accent,
                            showDivider: repo != null,
                            onChanged: (v) => widget.themeController.setHighContrast(v),
                          ),
                          if (repo != null) ...[
                            _buildSwitchOption(
                              context: context,
                              title: 'Hard Mode',
                              subtitle: 'Revealed hints must be used in later guesses',
                              icon: Icons.shield_outlined,
                              value: repo.getHardMode(),
                              accent: accent,
                              showDivider: true,
                              onChanged: (v) async {
                                await repo.setHardMode(v);
                                if (mounted) {
                                  setState(() {});
                                }
                              },
                            ),
                            _buildSwitchOption(
                              context: context,
                              title: 'Haptic Feedback',
                              subtitle: 'Vibrate on key presses and errors',
                              icon: Icons.vibration_rounded,
                              value: repo.getHapticsEnabled(),
                              accent: accent,
                              showDivider: false,
                              onChanged: (v) async {
                                await repo.setHapticsEnabled(v);
                                if (mounted) {
                                  setState(() {});
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Color accent,
    required bool showDivider,
    required ValueChanged<bool> onChanged,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: value ? accent : AppColors.text(context),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.absent,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                activeThumbColor: accent,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.dividerColor(context),
          ),
      ],
    );
  }

  Widget _buildThemeOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required ThemeMode mode,
    required bool isSelected,
    required Color accent,
    required bool showDivider,
  }) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => widget.themeController.setThemeMode(mode),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? accent : AppColors.text(context),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.absent,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: accent,
                  ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.dividerColor(context),
          ),
      ],
    );
  }
}
