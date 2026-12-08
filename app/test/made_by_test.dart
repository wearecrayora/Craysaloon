import 'package:craysalon/core/platform/external_link.dart';
import 'package:craysalon/core/ui/made_by.dart';
import 'package:craysalon/features/privacy/consent_notice.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Developed by [Crayora logo]" names the maker and opens Crayora's site.
void main() {
  Future<_Link> pump(
    WidgetTester tester,
    Locale locale, {
    Brightness brightness = Brightness.light,
  }) async {
    final link = _Link();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [externalLinkProvider.overrideWithValue(link)],
        child: MaterialApp(
          locale: locale,
          theme: ThemeData(brightness: brightness),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const Scaffold(body: MadeByCrayora()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return link;
  }

  String assetShown(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    return (image.image as AssetImage).assetName;
  }

  testWidgets(
    'shows the logo, is read as one link, opens www.crayoratech.com',
    (tester) async {
      final handle = tester.ensureSemantics();
      final link = await pump(tester, const Locale('en'));
      expect(find.text('Developed by'), findsOneWidget);
      expect(
        find.text('Developed by Crayora'),
        findsNothing,
      ); // the logo says it
      expect(assetShown(tester), crayoraLogoDark);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Developed by Crayora')),
        matchesSemantics(
          isLink: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          label: 'Developed by Crayora',
        ),
      );
      await tester.tap(find.byType(InkWell));
      expect(link.opened, [Uri.parse('https://www.crayoratech.com')]);
      final h = tester.getSize(find.byType(InkWell)).height;
      expect(h, inInclusiveRange(48, 64));
      handle.dispose();
    },
  );

  testWidgets('the white logo on a dark theme', (tester) async {
    await pump(tester, const Locale('en'), brightness: Brightness.dark);
    expect(assetShown(tester), crayoraLogoWhite);
  });

  testWidgets('in Hindi the words follow the logo, the name untranslated', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const Locale('hi'));
    expect(find.text('द्वारा विकसित'), findsOneWidget);
    expect(find.bySemanticsLabel('Crayora द्वारा विकसित'), findsOneWidget);
    handle.dispose();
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
