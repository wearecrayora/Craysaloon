import 'package:craysalon/core/platform/external_link.dart';
import 'package:craysalon/core/ui/made_by.dart';
import 'package:craysalon/features/privacy/consent_notice.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Developed by Crayora" names the maker and opens Crayora's site.
void main() {
  Future<_Link> pump(WidgetTester tester, Locale locale) async {
    final link = _Link();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [externalLinkProvider.overrideWithValue(link)],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const Scaffold(body: MadeByCrayora()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return link;
  }

  testWidgets('says who made the app, and opens www.crayoratech.com', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final link = await pump(tester, const Locale('en'));
    expect(find.text('Developed by Crayora'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Developed by Crayora')),
      matchesSemantics(
        isLink: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
        label: 'Developed by Crayora',
      ),
    );
    await tester.tap(find.text('Developed by Crayora'));
    expect(link.opened, [Uri.parse('https://www.crayoratech.com')]);
    final h = tester.getSize(find.byType(InkWell)).height;
    expect(h, inInclusiveRange(48, 64));
    handle.dispose();
  });

  testWidgets('in Hindi too, with the name untranslated', (tester) async {
    await pump(tester, const Locale('hi'));
    expect(find.text('Crayora द्वारा विकसित'), findsOneWidget);
  });
}

class _Link implements ExternalLink {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }
}
