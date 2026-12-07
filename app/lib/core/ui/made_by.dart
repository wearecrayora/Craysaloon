import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/privacy/consent_notice.dart' show externalLinkProvider;
import '../../l10n/app_localizations.dart';

/// Crayora's own site. One place, so the app and its tests agree.
final Uri crayoraSiteUrl = Uri.parse('https://www.crayoratech.com');

/// "Developed by Crayora", opening Crayora's site. Quiet, at the foot of the
/// join screen, Me and More: the app is the salon's (white-label), so the
/// maker's name is small, neutral, and never in the bar.
class MadeByCrayora extends ConsumerWidget {
  const MadeByCrayora({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant);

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
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  l10n.developedByCrayora,
                  textAlign: TextAlign.center,
                  style: style?.copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
