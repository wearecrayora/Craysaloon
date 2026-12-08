import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/privacy/consent_notice.dart' show externalLinkProvider;
import '../../l10n/app_localizations.dart';

/// Crayora's own site. One place, so the app and its tests agree.
final Uri crayoraSiteUrl = Uri.parse('https://www.crayoratech.com');

/// The two versions of Crayora's logo: dark ink for light surfaces, white for
/// dark ones (8 Dec 2026, the user's request: the logo, not the name in text).
const crayoraLogoDark = 'assets/brand/crayora-dark.png';
const crayoraLogoWhite = 'assets/brand/crayora-white.png';

/// "Developed by [Crayora logo]", opening Crayora's site. Quiet, at the foot
/// of the join screen, Me and More: the app is the salon's (white-label), so
/// the maker's mark is small, neutral, and never in the bar. The logo is
/// Crayora's own and is never tinted with the salon's colour. A screen reader
/// hears the whole sentence, "Developed by Crayora", as one link.
class MadeByCrayora extends ConsumerWidget {
  const MadeByCrayora({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final dark = theme.brightness == Brightness.dark;

    final logo = Image.asset(
      dark ? crayoraLogoWhite : crayoraLogoDark,
      height: 18,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );

    return Center(
      child: Semantics(
        link: true,
        child: InkWell(
          onTap: () => ref.read(externalLinkProvider).open(crayoraSiteUrl),
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            // A 48dp target, however short the words.
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              // The words and the logo are read as one sentence.
              child: Semantics(
                label: l10n.developedByCrayora,
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (l10n.developedByBefore.isNotEmpty) ...[
                      Text(l10n.developedByBefore, style: style),
                      const SizedBox(width: 6),
                    ],
                    logo,
                    if (l10n.developedByAfter.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(l10n.developedByAfter, style: style),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
