import 'package:craysalon/app/providers.dart';
import 'package:craysalon/app/router.dart';
import 'package:craysalon/data/local/branding_store.dart';
import 'package:craysalon/data/local/cache_db.dart';
import 'package:craysalon/data/local/outbox.dart';
import 'package:craysalon/data/repositories/day_repository.dart';
import 'package:craysalon/data/repositories/records_repository.dart';
import 'package:craysalon/domain/customer/customer.dart';
import 'package:craysalon/domain/join/cray_api.dart';
import 'package:craysalon/domain/records/records.dart';
import 'package:craysalon/domain/salon/salon_account.dart';
import 'package:craysalon/features/banners/banners_providers.dart';
import 'package:craysalon/features/join/join_controller.dart';
import 'package:craysalon/features/notifications/push_registration.dart';
import 'package:craysalon/features/owner/hours_screens.dart';
import 'package:craysalon/features/owner/logins_screen.dart';
import 'package:craysalon/features/privacy/your_data_controller.dart';
import 'package:craysalon/features/referral/referral_screen.dart';
import 'package:craysalon/features/salon/salon_account.dart';
import 'package:craysalon/features/salon/salon_home.dart';
import 'package:craysalon/features/visit/visit_cards.dart';
import 'package:craysalon/features/wallet/add_money_screen.dart';
import 'package:craysalon/features/wallet/wallet_controller.dart';
import 'package:craysalon/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'banners_test.dart' show FakeBannersApi;
import 'day_screen_test.dart' show FakeAccount;
import 'logins_screen_test.dart' show FakeLogins;
import 'outbox_test.dart' show FakeBookings;
import 'owner_more_test.dart' show FakeHours;
import 'push_ack_test.dart' show FakePushApi;
import 'referral_test.dart' show FakeReferralApi;
import 'salon_home_test.dart' show FakeNotifications, FakeShortcut;
import 'support/fake_cray_api.dart';
import 'support/fake_customer_api.dart';
import 'visit_test.dart' show FakeVisitApi;
import 'wallet_test.dart' show FakeSheet, FakeWalletApi;
import 'your_data_test.dart' show FakePrivacyApi;

/// Feature test plan (7 Dec 2026), channel B: every tappable thing on every
/// screen of each shell, tapped - one at a time, each on a freshly started app
/// at that screen, so one tap's sheet or navigation never hides the next.
///
/// A tap is "a semantics tap": the same action TalkBack performs, so anything
/// a person can reach, by finger or by screen reader, is in the crawl. A tap
/// that throws - a crash, an overflow, a call the screen should never make -
/// fails the test and names the screen and the control.
const _salon = '11111111-0000-4000-8000-000000000001';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'cray.shortcut_offered': true}));

  final branding = CachedBranding(
    salonId: _salon,
    displayName: 'Studio Nine',
    version: 3,
    document: publishedBranding(displayName: 'Studio Nine'),
  );

  List<Override> customer() {
    final soon = DateTime.now().add(const Duration(days: 2));
    final api = FakeCustomerApi()
      ..due = NextDue(dueOn: DateTime.now().add(const Duration(days: 5)), serviceName: 'Haircut')
      ..startCode = '4821'
      ..upcomingList = [
        UpcomingBooking(
          id: 'b-9',
          startsAt: DateTime(soon.year, soon.month, soon.day, 16, 30),
          endsAt: DateTime(soon.year, soon.month, soon.day, 17, 30),
          status: 'confirmed',
          totalPaise: 75000,
          serviceNames: 'Haircut + Head massage',
          staffName: 'Suresh',
        ),
      ]
      ..closedList = [
        UpcomingBooking(
          id: 'b-4',
          startsAt: DateTime(2026, 8, 30, 11),
          endsAt: DateTime(2026, 8, 30, 12),
          status: 'cancelled',
          totalPaise: 80000,
          serviceNames: 'Hair spa',
        ),
      ]
      ..visitsList = [
        PastVisit(
          id: 'v1',
          completedAt: DateTime(2026, 9, 12),
          amountPaise: 75000,
          paid: false,
          serviceNames: 'Haircut + Head massage',
          staffName: 'Suresh',
        ),
      ]
      ..documentList = [
        SalonDocument(
          kind: DocumentKind.taxInvoice,
          number: 'INV/2627/00001',
          issuedAt: DateTime(2026, 9, 12),
          visitId: 'v1',
          totalPaise: 75000,
          taxablePaise: 71429,
          cgstPaise: 1786,
          sgstPaise: 1785,
          gstRateBp: 500,
          gstin: '29ABCDE1234F1Z5',
          lines: const [DocumentLine(kind: 'service', name: 'Haircut', pricePaise: 75000)],
        ),
      ];
    return [
      crayApiProvider.overrideWithValue(api),
      walletApiProvider.overrideWithValue(FakeWalletApi()),
      paymentSheetProvider.overrideWithValue(FakeSheet()),
      referralApiProvider.overrideWithValue(FakeReferralApi()),
      privacyApiProvider.overrideWithValue(FakePrivacyApi()),
      visitApiProvider.overrideWithValue(FakeVisitApi()),
      pushApiProvider.overrideWithValue(FakePushApi()),
    ];
  }

  List<Override> salon(CacheDb cache) {
    final outbox = Outbox(cache);
    return [
      crayApiProvider.overrideWithValue(FakeCrayApi()),
      staffLoginsApiProvider.overrideWithValue(FakeLogins()),
      bannersApiProvider.overrideWithValue(FakeBannersApi()),
      pushApiProvider.overrideWithValue(FakePushApi()),
      cacheDbProvider.overrideWithValue(cache),
      outboxProvider.overrideWithValue(outbox),
      dayRepositoryProvider.overrideWithValue(
        DayRepository(remote: FakeBookings(), cache: cache, outbox: outbox, salonId: _salon),
      ),
      salonHoursApiProvider.overrideWithValue(FakeHours()
        ..shiftList = const [Shift(staffId: 'st-1', day: 1, starts: '10:00', ends: '20:00')]),
      staffProvider.overrideWith(
        (ref) async => const Cached([StaffMember(id: 'st-1', name: 'Suresh', active: true)], fromCache: false),
      ),
      salonAccountApiProvider.overrideWithValue(
        FakeAccount(
          const SalonBilling(state: 'active', readOnly: false, plan: 'Growth', monthlyPricePaise: 899900),
          profile: const SalonProfile(
            displayName: 'Studio Nine',
            legalName: 'Studio Nine Private Limited',
            address: '12 MG Road, Bengaluru 560001',
            email: 'hello@studionine.example',
            gstNumber: '29ABCDE1234F1Z5',
            gstRateBp: 500,
            walletRule: {'topup_paise': 50000, 'bonus_paise': 5000, 'min_topup_paise': 50000},
            rewardRule: {'referrer_paise': 10000, 'referred_paise': 5000},
            reminderCycleDays: 30,
            grievanceName: 'Sunita Rao',
            grievanceEmail: 'privacy@studionine.example',
          ),
        ),
      ),
    ];
  }

  /// Starts the app as [role], at [route]. A tall screen, so a whole page is
  /// on it and nothing needs scrolling to be found.
  Future<GoRouterLike> boot(WidgetTester tester, String role, List<Override> overrides, String route, int n) async {
    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey('$role $route $n'),
        overrides: [
          sessionProvider.overrideWithValue(AppSession(appRole: role, salonId: _salon)),
          initialBrandingProvider.overrideWithValue(branding),
          homeShortcutProvider.overrideWithValue(FakeShortcut(supported: false)),
          salonNotificationsProvider.overrideWithValue(FakeNotifications()),
          ...overrides,
        ],
        child: const MediaQuery(data: MediaQueryData(size: Size(400, 2000)), child: CraySalonApp()),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(CraySalonApp)));
    final router = container.read(routerProvider);
    router.go(route);
    await settle(tester);
    return GoRouterLike(() => router.routerDelegate.currentConfiguration.uri.toString());
  }

  List<SemanticsNode> tappables() => find.semantics
      .byAction(SemanticsAction.tap)
      .evaluate()
      .where((n) => !n.isInvisible && !n.isMergedIntoParent)
      .toList();

  String describe(SemanticsNode n) {
    final d = n.getSemanticsData();
    final words = [d.label, d.value, d.tooltip].where((s) => s.isNotEmpty).join(' / ').replaceAll('\n', ' ');
    return words.isEmpty ? '(unlabelled #${n.id})' : words;
  }

  Future<void> crawl(
    WidgetTester tester, {
    required String role,
    required List<String> routes,
    required List<Override> Function() overrides,
  }) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final handle = tester.ensureSemantics();
    final problems = <String>[];
    var taps = 0;
    var n = 0;

    for (final route in routes) {
      await boot(tester, role, overrides(), route, n++);
      final opened = tester.takeException();
      if (opened != null) problems.add('$role $route: opening it threw $opened');
      final count = tappables().length;
      // ignore: avoid_print
      if (const bool.fromEnvironment('LIST_TAPS')) print('$role $route: ${tappables().map(describe).join(' | ')}');
      for (var i = 0; i < count; i++) {
        final at = await boot(tester, role, overrides(), route, n++);
        final nodes = tappables();
        if (i >= nodes.length) break;
        final what = describe(nodes[i]);
        tester.semantics.performAction(find.semantics.byPredicate((x) => x.id == nodes[i].id), SemanticsAction.tap);
        await settle(tester);
        taps++;
        final err = tester.takeException();
        if (err != null) problems.add('$role $route  tap "$what" -> ${at.location}: $err');
        // Any sheet or dialog that opened can be dismissed, and dismissing it
        // must not throw either.
        await tester.binding.handlePopRoute();
        await settle(tester);
        final err2 = tester.takeException();
        if (err2 != null) problems.add('$role $route  back after "$what": $err2');
      }
    }
    handle.dispose();
    // ignore: avoid_print
    print('$role: $taps taps on ${routes.length} screens, ${problems.length} problems');
    expect(problems, isEmpty, reason: problems.join('\n'));
  }

  testWidgets('customer: every control on every screen', (tester) async {
    await crawl(tester, role: 'customer', overrides: customer, routes: const [
      '/home', '/book', '/bookings', '/wallet', '/wallet/add', '/me', '/me/edit', '/your-data',
      '/visits', '/documents', '/booking/b-9', '/refer', '/search',
    ]);
  });

  testWidgets('owner: every control on every screen', (tester) async {
    final cache = CacheDb(NativeDatabase.memory());
    addTearDown(cache.close);
    await crawl(tester, role: 'owner', overrides: () => salon(cache), routes: const [
      '/day', '/day/walk-in', '/attention', '/customers', '/dashboard', '/more', '/more/rules',
      '/more/hours', '/more/billing', '/more/profile', '/more/banners', '/staff', '/staff/st-1/hours',
      '/staff/logins', '/catalogue/services', '/catalogue/addons',
    ]);
  });

  testWidgets('stylist: every control on every screen', (tester) async {
    final cache = CacheDb(NativeDatabase.memory());
    addTearDown(cache.close);
    await crawl(tester, role: 'staff', overrides: () => salon(cache), routes: const [
      '/day', '/day/walk-in', '/attention', '/customers', '/dashboard', '/more', '/more/rules',
      '/more/hours', '/more/billing', '/more/profile', '/more/banners', '/staff', '/staff/st-1/hours',
      '/staff/logins', '/catalogue/services', '/catalogue/addons',
    ]);
  });

  // AN-3: the stylist's More menu never offered these, but a link or a
  // restored route reached them, and every save there failed at the database.
  testWidgets('stylist: owner-only screens are not reachable, and hours are read-only', (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cache = CacheDb(NativeDatabase.memory());
    addTearDown(cache.close);
    var n = 0;
    for (final route in const ['/dashboard', '/more/banners', '/more/billing', '/staff/logins']) {
      final at = await boot(tester, 'staff', salon(cache), route, n++);
      expect(at.location, '/day', reason: route);
    }
    for (final role in const ['manager', 'owner']) {
      final at = await boot(tester, role, salon(cache), '/more/banners', n++);
      expect(at.location, '/more/banners', reason: role);
    }
    final managerLogins = await boot(tester, 'manager', salon(cache), '/staff/logins', n++);
    expect(managerLogins.location, '/day');

    await boot(tester, 'staff', salon(cache), '/staff/st-1/hours', n++);
    expect(find.byType(FilledButton), findsNothing);
    expect(tester.widgetList<Switch>(find.byType(Switch)).every((s) => s.onChanged == null), isTrue);
    await boot(tester, 'owner', salon(cache), '/staff/st-1/hours', n++);
    expect(find.byType(FilledButton), findsOneWidget);
  });
}

/// A spinner never settles; a second of frames is enough for any screen here.
Future<void> settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 3));
  } on FlutterError {
    await tester.pump(const Duration(seconds: 1));
  }
}


class GoRouterLike {
  GoRouterLike(this._where);
  final String Function() _where;
  String get location => _where();
}
