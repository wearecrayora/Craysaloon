import 'package:craysalon/app/providers.dart';
import 'package:craysalon/features/banners/banners_screen.dart';
import 'package:craysalon/features/banners/banners_providers.dart';
import 'package:craysalon/domain/banners/banners.dart';
import 'package:craysalon/features/app_config/app_config_providers.dart';
import 'package:craysalon/domain/app_config/app_config.dart';
import 'package:craysalon/core/ui/action_tile.dart';
import 'package:craysalon/core/platform/app_version.dart';
import 'package:craysalon/app/router.dart';
import 'package:craysalon/core/platform/otp_autofill.dart';
import 'package:craysalon/core/ui/service_icon.dart';
import 'package:craysalon/domain/customer/customer.dart';
import 'package:craysalon/data/local/branding_store.dart';
import 'package:craysalon/features/join/deep_link_listener.dart';
import 'package:craysalon/features/join/join_controller.dart';
import 'package:craysalon/features/join/join_screen.dart';
import 'package:craysalon/features/privacy/your_data_controller.dart';
import 'package:craysalon/features/salon/salon_home.dart';
import 'package:craysalon/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'salon_home_test.dart' show FakeNotifications, FakeShortcut;
import 'support/fake_cray_api.dart';
import 'support/fake_customer_api.dart';
import 'banners_test.dart' show FakeBannersApi;
import 'your_data_test.dart' show FakePrivacyApi;

/// The 21 Oct 2026 redesign: what it promises, held.
///
///   * the profile edits the name and language - never the phone, whose change
///     is a correction REQUEST (0118, RULES 4)
///   * the code is read from the SMS only through Android's consent prompt,
///     and only the code is taken from it
///   * search finds the salon's services and books one with only that chosen
///   * every service gets a picture, without the salon uploading one
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'cray.shortcut_offered': true}));

  final branding = CachedBranding(
    salonId: '11111111-0000-4000-8000-000000000001',
    displayName: 'Studio Nine Salon',
    version: 3,
    document: publishedBranding(),
  );

  Future<ProviderContainer> pump(
    WidgetTester tester,
    FakeCustomerApi api, {
    FakePrivacyApi? privacy,
    int build = 10,
    FakeBannersApi? banners,
  }) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          crayApiProvider.overrideWithValue(api),
          sessionProvider.overrideWithValue(api.session),
          initialBrandingProvider.overrideWithValue(branding),
          homeShortcutProvider.overrideWithValue(FakeShortcut(supported: false)),
          salonNotificationsProvider.overrideWithValue(FakeNotifications()),
          if (privacy != null) privacyApiProvider.overrideWithValue(privacy),
          appVersionProvider.overrideWithValue(_Build(build)),
          if (banners != null) bannersApiProvider.overrideWithValue(banners),
        ],
        child: const CraySalonApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(CraySalonApp)));
  }

  group('edit profile (0118)', () {
    testWidgets('the name is saved, and Save waits for a change', (tester) async {
      final api = FakeCustomerApi();
      final app = await pump(tester, api);
      app.read(routerProvider).push('/me/edit');
      await tester.pumpAndSettle();

      final save = find.widgetWithText(FilledButton, 'Save changes');
      expect(tester.widget<FilledButton>(save).onPressed, isNull,
          reason: 'nothing changed, nothing to save');

      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Asha R Rao');
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(api.savedProfile?.name, 'Asha R Rao');
      expect(find.text('Profile saved'), findsOneWidget);
    });

    testWidgets('a refused name says why, in words', (tester) async {
      final api = FakeCustomerApi();
      final app = await pump(tester, api);
      app.read(routerProvider).push('/me/edit');
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'A');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('A name needs 2 to 60 characters.'), findsOneWidget);
    });

    testWidgets("the email for receipts is the customer's own to give, and a bad one is refused",
        (tester) async {
      final api = FakeCustomerApi();
      final app = await pump(tester, api);
      app.read(routerProvider).push('/me/edit');
      await tester.pumpAndSettle();

      final email = find.widgetWithText(TextField, 'Email (optional)');
      await tester.enterText(email, 'asha@example');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('That does not look like an email address.'), findsWidgets);
      expect(api.profile?.email, isNull);

      await tester.enterText(email, 'Asha@Example.com');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await tester.pumpAndSettle();
      expect(api.profile?.email, 'asha@example.com');
      expect(find.text('Profile saved'), findsOneWidget);
    });

    testWidgets('the number is not a field: changing it is a correction request',
        (tester) async {
      final api = FakeCustomerApi();
      final privacy = FakePrivacyApi();
      final app = await pump(tester, api, privacy: privacy);
      app.read(routerProvider).push('/me/edit');
      await tester.pumpAndSettle();

      // Shown, masked, and not editable: the form's fields are the name and
      // the email (0132), and neither is the number.
      expect(find.text('+91 98xxx x4821'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.widgetWithText(TextField, 'Full name'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Email (optional)'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.text('Change your number'), findsOneWidget);
      await tester.tap(find.text('Ask for the change'));
      await tester.pumpAndSettle();

      expect(privacy.requested, ['correction']);
      expect(api.savedProfile, isNull, reason: 'no profile write carries a phone');
      expect(find.text('Asked. The salon has 30 days to answer.'), findsOneWidget);
    });
  });

  group('my bookings', () {
    FakeCustomerApi api0() {
      final soon = DateTime.now().add(const Duration(days: 3));
      return FakeCustomerApi()
        ..upcomingList = [
          UpcomingBooking(
            id: 'b-up',
            startsAt: DateTime(soon.year, soon.month, soon.day, 16, 30),
            endsAt: DateTime(soon.year, soon.month, soon.day, 17, 30),
            status: 'confirmed',
            totalPaise: 50000,
            serviceNames: 'Haircut',
          ),
        ]
        ..visitsList = [
          PastVisit(
            id: 'v-1',
            completedAt: DateTime(2026, 9, 12),
            amountPaise: 120000,
            paid: true,
            serviceNames: 'Haircut + Beard trim',
          ),
        ]
        ..closedList = [
          UpcomingBooking(
            id: 'b-x',
            startsAt: DateTime(2026, 8, 30, 11),
            endsAt: DateTime(2026, 8, 30, 12),
            status: 'cancelled',
            totalPaise: 80000,
            serviceNames: 'Gold facial',
          ),
        ];
    }

    testWidgets('upcoming, done and cancelled are in one place', (tester) async {
      final app = await pump(tester, api0());
      app.read(routerProvider).go('/bookings');
      await tester.pumpAndSettle();

      expect(find.text('My bookings'), findsWidgets);
      expect(find.text('In 3 days · 4:30 PM'), findsOneWidget);
      expect(find.text('Haircut + Beard trim'), findsOneWidget);
      expect(find.text('Gold facial'), findsOneWidget);
      expect(find.text('Book again'), findsNWidgets(2));

      // Narrowing to Cancelled keeps only the cancelled one.
      await tester.ensureVisible(find.text('Cancelled · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelled · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Gold facial'), findsOneWidget);
      expect(find.text('Haircut + Beard trim'), findsNothing);
      expect(find.text('In 3 days · 4:30 PM'), findsNothing);
    });

    testWidgets('book again chooses the same service, and nothing else', (tester) async {
      final api = api0();
      final app = await pump(tester, api);
      app.read(routerProvider).go('/bookings');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Completed · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book again'));
      await tester.pumpAndSettle();

      final haircut = api.serviceList.where((s) => s.name == 'Haircut').firstOrNull;
      expect(app.read(routerProvider).state.uri.queryParameters['service'], haircut?.id);
    });

    testWidgets('right after booking: the moment, then the journey', (tester) async {
      final app = await pump(tester, api0());
      app.read(routerProvider).push('/booking/b-up?new=1');
      await tester.pumpAndSettle();
      expect(find.text("You're booked!"), findsOneWidget);
      expect(find.text('Your visit day'), findsOneWidget);

      // Opened again later, it is just the booking.
      app.read(routerProvider).pop();
      await tester.pumpAndSettle();
      app.read(routerProvider).push('/booking/b-up');
      await tester.pumpAndSettle();
      expect(find.text("You're booked!"), findsNothing);
    });

    testWidgets('the Bookings tab counts what is still to come', (tester) async {
      await pump(tester, api0());
      final bar = find.byType(NavigationBar);
      expect(find.descendant(of: bar, matching: find.text('Bookings')), findsOneWidget);
      expect(find.descendant(of: bar, matching: find.text('1')), findsWidgets);
    });
  });

  group('the app, from the console (0119)', () {
    testWidgets('the home tiles follow the console: its order, only what it ticked',
        (tester) async {
      final api = FakeCustomerApi()
        ..config = const AppConfig(homeTiles: ['bookings', 'book'], homeSections: ['quick']);
      await pump(tester, api);
      final grid = find.byType(ActionGrid);
      expect(find.descendant(of: grid, matching: find.byType(ActionTile)), findsNWidgets(2));
      final first = tester.getTopLeft(find.descendant(of: grid, matching: find.text('My bookings')));
      final second = tester.getTopLeft(find.descendant(of: grid, matching: find.text('Book')));
      expect(first.dx, lessThan(second.dx), reason: 'in the order the console chose');
      expect(find.descendant(of: grid, matching: find.text('Add money')), findsNothing);
    });

    testWidgets('a switch off hides the feature: adding money pauses, and says so',
        (tester) async {
      final api = FakeCustomerApi()..config = const AppConfig(switches: {'wallet_topup': false});
      final app = await pump(tester, api);
      expect(find.descendant(of: find.byType(ActionGrid), matching: find.text('Add money')),
          findsNothing);
      app.read(routerProvider).push('/wallet/add');
      await tester.pumpAndSettle();
      expect(find.textContaining('Adding money in the app is paused'), findsOneWidget);
    });

    testWidgets("the salon's announcement is on the home screen", (tester) async {
      final api = FakeCustomerApi()
        ..announcementList = [
          Announcement(
            id: 'a1',
            title: 'Closed on Diwali',
            body: 'Back on the 2nd',
            icon: 'event',
            endsAt: DateTime.now().add(const Duration(days: 2)),
          ),
        ];
      await pump(tester, api);
      expect(find.text('Closed on Diwali'), findsOneWidget);
      expect(find.text('Back on the 2nd'), findsOneWidget);
    });

    testWidgets('below the lowest build allowed, the app only asks for an update',
        (tester) async {
      final api = FakeCustomerApi()..config = const AppConfig(minBuild: 5, latestBuild: 5);
      await pump(tester, api, build: 3);
      expect(find.text('Please update the app'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('below the newest, it suggests updating - and can be dismissed', (tester) async {
      final api = FakeCustomerApi()..config = const AppConfig(minBuild: 1, latestBuild: 9);
      await pump(tester, api, build: 5);
      expect(find.text('A new version of the app is ready.'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('A new version of the app is ready.'), findsNothing);
    });

    testWidgets('categories show what the salon offers, and open search narrowed', (tester) async {
      final app = await pump(tester, FakeCustomerApi());
      expect(find.text('What are you looking for?'), findsOneWidget);
      await tester.tap(find.text('Beard'));
      await tester.pumpAndSettle();
      expect(app.read(routerProvider).state.uri.queryParameters['kind'], 'beard');
      expect(find.text('Beard trim'), findsOneWidget);
      expect(find.text('Haircut'), findsNothing, reason: 'narrowed to the kind tapped');
    });
  });

  group('27 Oct 2026', () {
    testWidgets('the start code is on the booking from the moment it is made', (tester) async {
      final soon = DateTime.now().add(const Duration(days: 4));
      final api = FakeCustomerApi()
        ..upcomingList = [
          UpcomingBooking(
            id: 'b-sat',
            startsAt: DateTime(soon.year, soon.month, soon.day, 11),
            endsAt: DateTime(soon.year, soon.month, soon.day, 12),
            status: 'confirmed',
            totalPaise: 50000,
            serviceNames: 'Haircut',
          ),
        ];
      final app = await pump(tester, api);
      app.read(routerProvider).push('/booking/b-sat?new=1');
      await tester.pumpAndSettle();
      expect(find.text('Your start code'), findsOneWidget);
      expect(find.text('4821'), findsOneWidget, reason: 'days before the visit, not only on the day');
    });

    testWidgets("light or dark is the customer's choice", (tester) async {
      final app = await pump(tester, FakeCustomerApi());
      app.read(routerProvider).go('/me');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Appearance'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.byType(NavigationBar))).brightness, Brightness.dark);
    });

    testWidgets("the salon's banners are on the customer's home", (tester) async {
      final banners = FakeBannersApi()
        ..list = [
          const SalonBanner(id: 'b1', imageUrl: 'https://example.invalid/b1.jpg', title: 'Diwali looks'),
        ];
      await pump(tester, FakeCustomerApi(), banners: banners);
      expect(find.byType(BannerCarousel), findsOneWidget);
      expect(find.byType(BannerFrame), findsOneWidget);
    });
  });

  group('search and booking', () {
    testWidgets('search finds a service and books it with only that chosen', (tester) async {
      final api = FakeCustomerApi();
      final app = await pump(tester, api);
      app.read(routerProvider).push('/search');
      await tester.pumpAndSettle();

      // Only what can be booked: an inactive service is not on the menu.
      final active = api.serviceList.where((s) => s.active).toList();
      final all = active.length;
      expect(find.text('All $all services'), findsOneWidget);

      final target = active.first;
      final word = target.name.split(' ').first;
      await tester.enterText(find.byType(TextField), word);
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsWidgets);

      await tester.tap(find.text(target.name).first);
      await tester.pumpAndSettle();

      // On the booking, that service is the one ticked, and Continue is live.
      expect(app.read(routerProvider).state.uri.queryParameters['service'], target.id);
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    });

    testWidgets('nothing found says so, with the word they typed', (tester) async {
      final app = await pump(tester, FakeCustomerApi());
      app.read(routerProvider).push('/search');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzqq');
      await tester.pumpAndSettle();
      expect(find.textContaining('"zzqq"'), findsOneWidget);
    });
  });

  group('the code from the SMS', () {
    test('only the six-digit code is taken from the message', () {
      expect(codeIn('Your verification code is 482913. Valid for 1 minute.'), '482913');
      expect(codeIn('482913 is your code'), '482913');
      // A longer number is not a code, and neither is a phone number.
      expect(codeIn('Call 9812344821 for help'), isNull);
      expect(codeIn('No digits here'), isNull);
    });

    testWidgets('allowed on the phone, the code fills in and is checked at once',
        (tester) async {
      final api = FakeCrayApi(salon: fakeSalon(displayName: 'Studio Nine Salon'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            crayApiProvider.overrideWithValue(api),
            deviceKeyProvider.overrideWithValue('test-device'),
            otpAutofillProvider.overrideWithValue(_Autofill('573649')),
            appLinkStreamProvider.overrideWithValue(const Stream.empty()),
          ],
          child: const CraySalonApp(),
        ),
      );
      await tester.pumpAndSettle();
      final join = ProviderScope.containerOf(tester.element(find.byType(JoinScreen)))
          .read(joinControllerProvider.notifier);
      await join.submitCode('CRAY-22335S');
      join.confirmSalon();
      join.markNoticeRead();
      join.setNoticeAccepted(true);
      join.setAdult(true);
      await join.submitPhone('9812344821');
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Studio Nine Salon'), findsOneWidget);
    });
  });

  test('every service gets a picture, from its own words', () {
    expect(serviceIcon('Haircut'), Icons.content_cut);
    expect(serviceIcon('Beard shape and colour', category: 'Beard'), Icons.face_6_outlined);
    expect(serviceIcon('Gold facial'), Icons.face_retouching_natural);
    expect(serviceIcon('बाल कटिंग'), Icons.content_cut);
    expect(serviceIcon('Something new'), Icons.spa_outlined);
  });
}

class _Autofill implements OtpAutofill {
  _Autofill(this.code);

  final String code;

  @override
  Future<String?> listen() async => code;

  @override
  Future<void> cancel() async {}
}

class _Build implements AppVersion {
  const _Build(this.n);

  final int n;

  @override
  Future<int> build() async => n;
}
