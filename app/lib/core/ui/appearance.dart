import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../main.dart' show themeModeProvider;

/// The name of a theme mode, as the person reads it.
String themeModeName(AppL10n l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.light => l10n.appearanceLight,
  ThemeMode.dark => l10n.appearanceDark,
  ThemeMode.system => l10n.appearanceSystem,
};

IconData themeModeIcon(ThemeMode mode) => switch (mode) {
  ThemeMode.light => Icons.light_mode_outlined,
  ThemeMode.dark => Icons.dark_mode_outlined,
  ThemeMode.system => Icons.brightness_auto_outlined,
};

/// Light, dark, or as the phone is set - applied at once, kept on the phone.
Future<void> pickAppearance(BuildContext context, WidgetRef ref) async {
  final l10n = AppL10n.of(context);
  final current = ref.read(themeModeProvider);
  final choice = await showModalBottomSheet<ThemeMode>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l10n.appearanceTitle, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final mode in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
            ListTile(
              minTileHeight: 56,
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(themeModeIcon(mode)),
              title: Text(themeModeName(l10n, mode)),
              trailing: mode == current ? const Icon(Icons.check_circle) : null,
              onTap: () => Navigator.of(context).pop(mode),
            ),
        ],
      ),
    ),
  );
  if (choice != null) ref.read(themeModeProvider.notifier).select(choice);
}
