import 'package:craysalon/core/platform/external_link.dart';
import 'package:craysalon/domain/ratings/ratings.dart';
import 'package:craysalon/domain/records/records.dart';
import 'package:craysalon/features/ratings/rating_widgets.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ratings and add-on relevance (0128).
///
///   * a one-star rating is offered the public review link exactly as a
///     five-star one is - no review gating, here or on the server
///   * where the owner set no link, nobody is offered one
///   * an add-on is offered only beside the services it is linked to - the
///     same links booking checks
void main() {

  Future<void> pump(WidgetTester tester, _FakeRatings api, ExternalLink link) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ratingApiProvider.overrideWithValue(api)],
        child: MaterialApp(
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: Scaffold(body: ListView(children: [RatingCard(link: link)])),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> rate(WidgetTester tester, int stars) async {
    await tester.tap(find.byTooltip(stars == 1 ? '1 star' : '$stars stars').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send rating'));
    await tester.pumpAndSettle();
  }

  for (final stars in [1, 5]) {
    testWidgets('$stars-star rating is offered the public review link', (tester) async {
      final api = _FakeRatings('https://g.page/r/example');
      final link = _FakeLink();
      await pump(tester, api, link);

      expect(find.text('How was your visit?'), findsOneWidget);
      expect(find.textContaining('Haircut'), findsOneWidget);
      await rate(tester, stars);

      expect(api.rated.single, (visit: 'v1', stars: stars));
      expect(find.text('Thank you'), findsOneWidget);
      await tester.tap(find.text('Leave a public review'));
      await tester.pumpAndSettle();
      expect(link.opened.single.toString(), 'https://g.page/r/example');
    });
  }

  testWidgets('no link set: thanks, and no review button for anyone', (tester) async {
    final api = _FakeRatings(null);
    await pump(tester, api, _FakeLink());
    await rate(tester, 5);

    expect(find.text('Thank you'), findsOneWidget);
    expect(find.text('Leave a public review'), findsNothing);
  });

  testWidgets('nothing to rate: the card is not there', (tester) async {
    final api = _FakeRatings(null, prompt: null);
    await pump(tester, api, _FakeLink());
    expect(find.text('How was your visit?'), findsNothing);
  });

  test('an add-on is offered only with the services it is linked to', () {
    const none = AddOn(
      id: 'a1', name: 'Head massage', pricePaise: 10000,
      extraDurationMinutes: 10, active: true,
    );
    const tied = AddOn(
      id: 'a2', name: 'Beard oil', pricePaise: 5000,
      extraDurationMinutes: 0, active: true, serviceIds: ['beard'],
    );
    // Booking would refuse an unlinked pairing (0045), so it is never offered.
    expect(none.fits('haircut'), isFalse);
    expect(tied.fits('beard'), isTrue);
    expect(tied.fits('haircut'), isFalse);
  });
}

class _FakeRatings implements RatingApi {
  _FakeRatings(this.url, {this.prompt = const RatingPrompt(
    visitId: 'v1', completedAt: null, services: 'Haircut', staff: 'Ravi',
  )});

  final String? url;
  RatingPrompt? prompt;
  final rated = <({String visit, int stars})>[];

  @override
  Future<RatingPrompt?> myRatingPrompt() async => prompt;

  @override
  Future<RatingResult> rateVisit(String visitId, int stars, String? comment) async {
    rated.add((visit: visitId, stars: stars));
    prompt = null;
    // The server's rule (0128): the link for every rating, never by stars.
    return RatingResult(reviewUrl: url);
  }

  @override
  Future<RatingSummary> ratingSummary({int days = 90}) async => const RatingSummary(
        count: 0, average: null, low: 0, reviewUrl: null, recent: [],
      );

  @override
  Future<String?> setReviewUrl(String? url) async => null;
}

class _FakeLink implements ExternalLink {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }
}
