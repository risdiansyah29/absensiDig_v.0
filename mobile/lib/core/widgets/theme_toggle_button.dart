import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/theme_provider.dart';
import '../theme/app_theme.dart';

/// Tombol ikon ganti mode Terang / Gelap untuk AppBar dan halaman Login.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppSemanticColors.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkEffective(context);

    return IconButton(
      tooltip: isDark ? 'Ganti ke Mode Terang' : 'Ganti ke Mode Gelap',
      onPressed: () => themeProvider.toggleDarkLight(context),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: c.ink,
        size: 21,
      ),
    );
  }
}
