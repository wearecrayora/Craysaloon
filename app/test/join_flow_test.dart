import 'package:craysalon/domain/join/cray_api.dart';
import 'package:craysalon/features/join/join_controller.dart';
import 'package:craysalon/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_cray_api.dart';

/// The join flow, as a customer standing in a salon meets it.
///
/// The rules being asserted here are not UI preferences:
///   * the salon is known and NAMED before a phone number is asked for
///     (`RULES.md` 4.1, 4.2)
///   * the app wears the salon's brand from the moment the code resolves
///   * marketing consent starts OFF and is passed as the customer left it
///   * "already registered" never names the other salon (`RULES.md` 4.4)
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester tester, FakeCrayApi api) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          crayApiProvider.overrideWithValue(api),
          deviceKeyProvider.overrideWithValue('test-device'),
        ],
        child: const CraySalonApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The phone step shows the DPDP notice above the controls, so the button and
  /// the consent boxes start below the fold. **That is deliberate** (RULES
  /// 11.6a): a customer scrolls past what their data is for on the way to
  /// giving it. The test scrolls the same way a thumb does.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    // A ListView does not build what is off-screen, so ensureVisible cannot
    // find it - the notice has to be scrolled through, exactly as a thumb does.
    await tester.scrollUntilVisible(finder, 120,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  Future<void> tapBelow(WidgetTester tester, Finder finder) async {
    await scrollTo(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// The notice, folded into one card (27 Oct 2026): opened, scrolled to its
  /// end inside its own box, and only then agreed to.
  Future<void> openNotice(WidgetTester tester) async {
    final header = find.text('Privacy notice and terms');
    // Near the top: if the list has dropped it, back up the page first.
    if (header.evaluate().isEmpty) {
      await tester.scrollUntilVisible(header, -120, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
  }

  Future<void> readToEnd(WidgetTester tester) async {
    final end = find.text('End of the notice');
    await tester.scrollUntilVisible(end, 120,
        scrollable: find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).last);
    await tester.pumpAndSettle();
  }

  Future<void> readAndAgree(WidgetTester tester) async {
    await openNotice(tester);
    await readToEnd(tester);
    // Folded away again, so the page scrolls freely under the thumb.
    await openNotice(tester);
    await tapBelow(tester, find.text('I have read the notice and agree to the Terms of Service'));
  }

  /// Asks for the code, then looks at the foot of the page, where a refusal
  /// is said.
  Future<void> requestCode(WidgetTester tester) async {
    await tester.tap(find.text('Get my code'));
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    if (list.evaluate().isNotEmpty) {
      await tester.drag(list, const Offset(0, -4000));
      await tester.pumpAndSettle();
    }
  }

  /// The age question has no default (0110): every join answers it.
  Future<void> answerAdult(WidgetTester tester) => tapBelow(tester, find.text('18 or older'));

  Future<void> enterCode(WidgetTester tester, String code) async {
    // Below the scan card and the staff link - scrolled to, as a thumb would.
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), code);
    await tester.pumpAndSettle();
    // The sixth character submits by itself, as a person would see it; only a
    // short code needs the button.
    final body = code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '').replaceFirst('CRAY', '');
    if (body.length < 6) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('salon code first: the salon is named before any phone number', (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);

    // Nothing has asked for a phone number yet.
    expect(find.text('Find your salon'), findsOneWidget);
    expect(find.text('Your mobile number'), findsNothing);

    await enterCode(tester, 'cray 22335s');

    // Normalised before it was sent.
    expect(api.resolvedCodes, ['CRAY-22335S']);
    expect(find.text("You're joining Studio Nine Salon"), findsOneWidget);
  });

  testWidgets('the app wears the salon\'s brand from the moment the code resolves',
      (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);

    final before = Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme.primary;
    await enterCode(tester, 'CRAY-22335S');
    final after = Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme.primary;

    expect(before, isNot(const Color(0xFF1F6F5C)));
    expect(after, const Color(0xFF1F6F5C), reason: 'the login screen is already the salon\'s');
  });

  testWidgets('an unknown code and a salon in setup look identical', (tester) async {
    // The fake returns null for both, exactly as resolve_join_code does: a
    // leaked QR must not reveal that a salon is on its way.
    final api = FakeCrayApi();
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');

    expect(find.text("That code didn't match a salon. Check it and try again."), findsOneWidget);
    expect(find.text('Your mobile number'), findsNothing);
  });

  testWidgets('a number is verified, consent is passed as left, and the customer is in',
      (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your mobile number'), findsOneWidget);

    // The notice is on this screen - folded into one card, opened here - with
    // the salon named as the Data Fiduciary and the salon's OWN privacy
    // contact, not Crayora's (RULES 11.7).
    await openNotice(tester);
    expect(find.text('What Studio Nine Salon will know about you'), findsOneWidget);
    expect(find.text('Sunita Rao'), findsOneWidget);
    expect(find.text('privacy@studionine.example'), findsOneWidget);
    await openNotice(tester); // folded away again

    // The age question has no answer until the person gives one (0110).
    await scrollTo(tester, find.text('Under 18'));
    expect(
      tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>)).groupValue,
      isNull,
      reason: 'nothing is pre-selected',
    );

    // Marketing consent is opt-in, and starts unticked (RULES 11). WhatsApp is
    // not asked for while the paid channels are off (0108).
    await scrollTo(tester, find.text("Also send me offers, and a reminder when I'm due for a visit"));
    final offers = tester.widget<CheckboxListTile>(find.widgetWithText(
        CheckboxListTile, "Also send me offers, and a reminder when I'm due for a visit"));
    expect(offers.value, isFalse);
    expect(find.text('Offers on WhatsApp too'), findsNothing);

    await answerAdult(tester);
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);

    expect(api.startedCodes, ['CRAY-22335S']);
    expect(api.sentTo, ['8114325023']);
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    // The number is not echoed back in full to whoever is looking at the screen.
    expect(find.textContaining('8114325023'), findsNothing);
    expect(find.textContaining('5023'), findsOneWidget);

    // The sixth digit sends it - no button to find (21 Oct 2026).
    await tester.enterText(find.byType(TextField), '573649');
    await tester.pumpAndSettle();

    expect(api.verifications.single['promotional'], false);
    expect(api.verifications.single['whatsapp'], false);
    expect(api.verifications.single['age'], {'adult': true});
    expect(find.text('Welcome to Studio Nine Salon'), findsOneWidget);
  });

  testWidgets('under 18: a parent or guardian must agree, and no offers are asked for',
      (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tapBelow(tester, find.text('Under 18'));
    // A child is never asked for marketing consent (DPDP s.9).
    expect(find.text("Also send me offers, and a reminder when I'm due for a visit"), findsNothing);
    await scrollTo(tester, find.text('Offers and visit reminders are never sent to anyone under 18.'));
    expect(find.text('Offers and visit reminders are never sent to anyone under 18.'),
        findsOneWidget);

    // No guardian yet: refused BEFORE a code is spent.
    await scrollTo(tester, find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);
    expect(find.text('A parent or guardian must give their name and tick the box.'),
        findsOneWidget);
    expect(api.sentTo, isEmpty);

    await scrollTo(tester, find.text("Parent or guardian's full name"));
    await tester.enterText(find.widgetWithText(TextField, "Parent or guardian's full name"), 'Meena Rao');
    await tapBelow(tester, find.textContaining("I am this person's parent or guardian"));
    await requestCode(tester);
    expect(api.sentTo, ['8114325023']);

    // The sixth digit sends it - no button to find (21 Oct 2026).
    await tester.enterText(find.byType(TextField), '573649');
    await tester.pumpAndSettle();

    expect(api.verifications.single['age'],
        {'adult': false, 'guardian_name': 'Meena Rao', 'guardian_confirms': true});
    expect(api.verifications.single['promotional'], false);
  });

  testWidgets('the age question is answered before a code is sent', (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);

    expect(find.text('Please say whether you are 18 or older.'), findsOneWidget);
    expect(api.sentTo, isEmpty, reason: 'an unanswered question never costs an OTP');
  });

  testWidgets('a number bound elsewhere is refused WITHOUT naming the other salon',
      (tester) async {
    final api = FakeCrayApi(
      salon: fakeSalon(displayName: 'Salon Beta'),
      verifyError: const CrayApiException(CrayErrorKind.alreadyBound),
    );
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await answerAdult(tester);
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);
    // The sixth digit sends it - no button to find (21 Oct 2026).
    await tester.enterText(find.byType(TextField), '573649');
    await tester.pumpAndSettle();

    expect(find.text('This number is already registered with a salon.'), findsOneWidget);
    // Not "registered with Salon Alpha". The app is not told which salon, and
    // must not imply one either.
    expect(find.textContaining('Alpha'), findsNothing);
    expect(find.text('Welcome to Salon Beta'), findsNothing);
  });

  testWidgets('a blocked or suspended salon says so plainly, and blames nobody',
      (tester) async {
    final api = FakeCrayApi(
      salon: fakeSalon(),
      sendError: const CrayApiException(CrayErrorKind.salonUnavailable),
    );
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await answerAdult(tester);
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);

    expect(
      find.text("This salon can't take sign-ins right now. Please ask at the counter."),
      findsOneWidget,
    );
    expect(find.text('Enter the 6-digit code'), findsNothing);
  });

  testWidgets('a wrong code says how many tries are left', (tester) async {
    final api = FakeCrayApi(
      salon: fakeSalon(),
      verifyError: const CrayApiException(CrayErrorKind.wrongCode, attemptsLeft: 2),
    );
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await answerAdult(tester);
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await readAndAgree(tester);
    await requestCode(tester);
    // The sixth digit sends it - no button to find (21 Oct 2026).
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pumpAndSettle();

    expect(find.text("That code didn't match. 2 left."), findsOneWidget);
  });

  testWidgets('the agree box stays locked until the notice is read to its end', (tester) async {
    final api = FakeCrayApi(salon: fakeSalon());
    await pump(tester, api);
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final agree = find.widgetWithText(CheckboxListTile, 'I have read the notice and agree to the Terms of Service');
    await scrollTo(tester, agree);
    expect(tester.widget<CheckboxListTile>(agree).onChanged, isNull,
        reason: 'locked before the notice has been read');
    expect(find.text('Read the notice to the end first'), findsOneWidget);

    await openNotice(tester);
    expect(find.text('Scroll to the end of the notice to continue.'), findsOneWidget);
    await readToEnd(tester);
    expect(find.text("You've read it all. You can tick the box now."), findsOneWidget);
    await openNotice(tester); // folded away again
    await scrollTo(tester, agree);
    expect(tester.widget<CheckboxListTile>(agree).onChanged, isNotNull);
    expect(tester.widget<CheckboxListTile>(agree).value, isFalse, reason: 'never ticked for anyone');

    // And no code is sent until it is ticked.
    await answerAdult(tester);
    await scrollTo(tester, find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, '8114325023');
    await requestCode(tester);
    expect(api.sentTo, isEmpty);
    expect(find.text('Please open the privacy notice, read it to the end and tick the box.'),
        findsOneWidget);
  });

  testWidgets('owners and staff have their own door, and their own account', (tester) async {
    final api = FakeCrayApi(salon: fakeSalon())..outcome = LoginOutcome.staff;
    await pump(tester, api);
    await tapBelow(tester, find.text('Salon owner or staff? Sign in here'));
    expect(find.text('Staff sign-in'), findsOneWidget);

    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    // Their work number - no customer notice or age question to agree to.
    expect(find.text('Your work number'), findsOneWidget);
    expect(find.text('Privacy notice and terms'), findsNothing);

    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await requestCode(tester);
    await tester.enterText(find.byType(TextField), '573649');
    await tester.pumpAndSettle();

    expect(api.verifications.single['as'], 'staff');
    expect(api.verifications.single['age'], isNull);
  });

  testWidgets('a number that is not a login is told so at the staff door', (tester) async {
    final api = FakeCrayApi(salon: fakeSalon())
      ..verifyError = const CrayApiException(CrayErrorKind.forbidden);
    await pump(tester, api);
    await tapBelow(tester, find.text('Salon owner or staff? Sign in here'));
    await enterCode(tester, 'CRAY-22335S');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), '8114325023');
    await requestCode(tester);
    await tester.enterText(find.byType(TextField), '573649');
    await tester.pumpAndSettle();
    expect(find.textContaining("This number isn't a login at this salon"), findsOneWidget);
  });
}
