// VISUAL CAPTURE OF EVERY SCREEN - for the alignment pass, not a gate.
//
// Every customer, owner and staff route from the screen sweep, the join flow,
// and the sheets and pushed screens a route alone does not reach, rendered at
// a small phone (360 x 740) with real fonts, to PNGs. Runs only when asked:
//
//   VISUAL_OUT=<dir> flutter test test/visual/every_screen_capture_test.dart
@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:craysalon/app/providers.dart';
import 'package:craysalon/app/router.dart';
import 'package:craysalon/data/local/branding_store.dart';
import 'package:craysalon/data/local/cache_db.dart';
import 'package:craysalon/data/local/outbox.dart';
import 'package:craysalon/data/repositories/day_repository.dart';
import 'package:craysalon/data/repositories/records_repository.dart' show Cached;
import 'package:craysalon/domain/customer/customer.dart';
import 'package:craysalon/domain/dashboard/growth.dart';
import 'package:craysalon/domain/join/cray_api.dart';
import 'package:craysalon/domain/ratings/ratings.dart';
import 'package:craysalon/domain/records/records.dart';
import 'package:craysalon/domain/salon/salon_account.dart';
import 'package:craysalon/features/dashboard/growth_widgets.dart';
import 'package:craysalon/features/join/deep_link_listener.dart';
import 'package:craysalon/features/join/join_controller.dart';
import 'package:craysalon/features/owner/hours_screens.dart';
import 'package:craysalon/features/owner/logins_screen.dart';
import 'package:craysalon/features/ratings/rating_widgets.dart';
import 'package:craysalon/features/salon/salon_account.dart';
import 'package:craysalon/features/salon/salon_home.dart';
import 'package:craysalon/features/wallet/wallet_controller.dart';
import 'package:craysalon/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../day_screen_test.dart' show FakeAccount;
import '../logins_screen_test.dart' show FakeLogins;
import '../outbox_test.dart' show FakeBookings;
import '../owner_more_test.dart' show FakeHours;
import '../salon_home_test.dart' show FakeNotifications, FakeShortcut;
import '../support/fake_cray_api.dart';
import '../support/fake_customer_api.dart';
import '../wallet_test.dart' show FakeWalletApi;
import 'capture_test.dart' show designBranding;

final _out = Platform.environment['VISUAL_OUT'];
const _salonId = '11111111-0000-4000-8000-000000000001';

Future<void> _loadFonts() async {
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
  }

  for (final family in ['Poppins', 'Inter', 'Roboto']) {
    await load(family, r'C:\Windows\Fonts\segoeui.ttf');
    await load(family, r'C:\Windows\Fonts\seguisb.ttf');
  }
  // The fake join salon's heading face; any serif stands in for it here.
  await load('Fraunces', r'C:\Windows\Fonts\georgia.ttf');
  await load('Fraunces', r'C:\Windows\Fonts\georgiab.ttf');
  await load('Noto Sans Devanagari', r'C:\Windows\Fonts\Nirmala.ttc');
  await load(
    'MaterialIcons',
    r'C:\Users\JYOTIRANJAN\dev\flutter\bin\cache\dart-sdk\bin\resources\devtools\assets\fonts\MaterialIcons-Regular.otf',
  );
}

Future<void> _save(WidgetTester tester, String name) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('capture')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2));
  final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  File('$_out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

String _slug(String route) =>
    route == '/' ? 'root' : route.substring(1).replaceAll(RegExp(r'[^a-z0-9]+'), '_');

class _Ratings implements RatingApi {
  @override
  Future<RatingPrompt?> myRatingPrompt() async => const RatingPrompt(
        visitId: 'v1', completedAt: null, services: 'Haircut, Head massage', staff: 'Suresh Kumar',
      );
  @override
  Future<RatingResult> rateVisit(String visitId, int stars, String? comment) async =>
      const RatingResult(reviewUrl: 'https://g.page/r/studio9/review');
  @override
  Future<RatingSummary> ratingSummary({int days = 90}) async => RatingSummary(
        count: 12, average: 4.3, low: 2, reviewUrl: 'https://g.page/r/studio9/review',
        recent: [
          RecentRating(name: 'Asha Rao', stars: 5, comment: 'Lovely cut, will be back', at: DateTime(2026, 12, 5)),
          RecentRating(name: 'Ravi Menon', stars: 2, comment: 'Waited forty minutes past my time', at: DateTime(2026, 12, 4)),
          RecentRating(name: '****4821', stars: 4, comment: null, at: DateTime(2026, 12, 3)),
        ],
      );
  @override
  Future<String?> setReviewUrl(String? url) async => null;
}

class _Growth implements GrowthApi {
  @override
  Future<List<DueCustomer>> dueCustomers() async => [
        DueCustomer(id: 'c1', name: 'Hari Prasad', phone: '9722200008', lastVisitAt: DateTime(2026, 11, 1),
            dueOn: DateTime(2026, 12, 1), daysOverdue: 6, state: 'due', visits: 4),
        DueCustomer(id: 'c2', name: 'Esha Kulkarni-Deshpande', phone: null, lastVisitAt: DateTime(2026, 11, 12),
            dueOn: DateTime(2026, 12, 12), daysOverdue: 0, state: 'soon', visits: 2),
        DueCustomer(id: 'c3', name: 'Asha', phone: '+919722200001', lastVisitAt: DateTime(2026, 9, 1),
            dueOn: DateTime(2026, 10, 1), daysOverdue: 67, state: 'lapsed', visits: 9),
      ];
  @override
  Future<Insights> insights({int days = 30}) async => throw const CrayApiException(CrayErrorKind.server);
  @override
  Future<WinBackRefusal?> setWinBack(String? offer, int days) async => null;
}

/// A test with real shadows, restored before the body ends: the framework
/// checks painting flags then, before any tear-down runs.
void shot(String description, Future<void> Function(WidgetTester) body) {
  testWidgets(description, (tester) async {
    debugDisableShadows = false;
    try {
      await body(tester);
    } finally {
      debugDisableShadows = true;
    }
  });
}

void main() {
  if (_out == null) {
    test('every-screen capture (set VISUAL_OUT to run)', () {}, skip: 'VISUAL_OUT not set');
    return;
  }
  setUpAll(_loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({'cray.shortcut_offered': true}));

  final branding = CachedBranding(
    salonId: _salonId, displayName: 'Studio Nine Unisex Family Salon', version: 7, document: designBranding(),
  );

  Future<ProviderContainer> pump(WidgetTester tester, String role, List<Override> overrides,
      {bool dark = false}) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('capture'),
        child: ProviderScope(
          overrides: [
            sessionProvider.overrideWithValue(AppSession(appRole: role, salonId: _salonId)),
            initialBrandingProvider.overrideWithValue(branding),
            homeShortcutProvider.overrideWithValue(FakeShortcut(supported: false)),
            salonNotificationsProvider.overrideWithValue(FakeNotifications()),
            ratingApiProvider.overrideWithValue(_Ratings()),
            growthApiProvider.overrideWithValue(_Growth()),
            ...overrides,
          ],
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 740),
              platformBrightness: dark ? Brightness.dark : Brightness.light,
            ),
            child: const CraySalonApp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(CraySalonApp)));
  }

  List<Override> customer() {
    final soon = DateTime.now().add(const Duration(days: 2));
    final api = FakeCustomerApi()
      ..due = NextDue(dueOn: DateTime(2026, 10, 14), serviceName: 'Hair spa and head massage')
      ..upcomingList = [
        UpcomingBooking(
          id: 'b-9',
          startsAt: DateTime(soon.year, soon.month, soon.day, 16, 30),
          endsAt: DateTime(soon.year, soon.month, soon.day, 17, 30),
          status: 'confirmed',
          totalPaise: 1250000,
          serviceNames: 'Haircut + Head massage + Beard shape and colour',
          staffName: 'Suresh Kumar',
        ),
      ]
      ..visitsList = [
        PastVisit(
          id: 'v1',
          completedAt: DateTime(2026, 9, 12),
          amountPaise: 1250000,
          paid: true,
          serviceNames: 'Haircut + Beard shape and colour + Hair spa',
          staffName: 'Suresh Kumar',
        ),
      ];
    return [
      crayApiProvider.overrideWithValue(api),
      walletApiProvider.overrideWithValue(FakeWalletApi()),
    ];
  }

  List<Override> owner(CacheDb cache) {
    final outbox = Outbox(cache);
    return [
      crayApiProvider.overrideWithValue(FakeCrayApi()),
      staffLoginsApiProvider.overrideWithValue(FakeLogins()),
      cacheDbProvider.overrideWithValue(cache),
      outboxProvider.overrideWithValue(outbox),
      dayRepositoryProvider.overrideWithValue(
        DayRepository(remote: FakeBookings(), cache: cache, outbox: outbox, salonId: _salonId),
      ),
      salonHoursApiProvider.overrideWithValue(FakeHours()
        ..shiftList = const [
          Shift(staffId: 'st-1', day: 1, starts: '10:00', ends: '20:00'),
          Shift(staffId: 'st-1', day: 6, starts: '09:00', ends: '21:00'),
        ]),
      staffProvider.overrideWith(
        (ref) async => const Cached(
          [StaffMember(id: 'st-1', name: 'Suresh Kumar', active: true)],
          fromCache: false,
        ),
      ),
      salonAccountApiProvider.overrideWithValue(
        FakeAccount(
          const SalonBilling(state: 'active', readOnly: false, plan: 'Pro', monthlyPricePaise: 999900),
          profile: const SalonProfile(
            displayName: 'Studio Nine Unisex Family Salon',
            legalName: 'Studio Nine Unisex Family Salon Private Limited',
            address: '12th Main Road, HAL 2nd Stage, Indiranagar, Bengaluru 560038',
            email: 'hello@studionine.example',
            gstNumber: '29ABCDE1234F1Z5',
            gstRateBp: 500,
            walletRule: {'topup_paise': 100000, 'bonus_paise': 15000, 'min_topup_paise': 20000},
            rewardRule: {'referrer_paise': 10000, 'referred_paise': 5000, 'referrer_monthly_cap': 10},
            reminderCycleDays: 45,
            cancellationPolicy: 'Free to cancel up to two hours before your time.',
            grievanceName: 'Sunita Rao',
            grievanceEmail: 'hello@studionine.example',
          ),
        ),
      ),
    ];
  }

  const customerRoutes = [
    '/home', '/book', '/bookings', '/wallet', '/me', '/visits', '/documents', '/booking/b-9',
    '/your-data', '/wallet/add', '/refer', '/me/edit', '/search',
  ];
  const ownerRoutes = [
    '/day', '/day/walk-in', '/attention', '/customers', '/dashboard', '/more', '/more/rules',
    '/more/hours', '/more/billing', '/more/profile', '/more/banners', '/staff', '/staff/st-1/hours',
    '/staff/logins', '/catalogue/services', '/catalogue/addons',
  ];

  shot('customer: every route', (tester) async {
    final c = await pump(tester, 'customer', customer());
    for (final r in customerRoutes) {
      c.read(routerProvider).go(r);
      await tester.pumpAndSettle();
      await _save(tester, 'customer_${_slug(r)}');
    }
    // The home scrolled, to see what sits below the fold.
    c.read(routerProvider).go('/home');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await _save(tester, 'customer_home_scrolled');
    // The rating sheet.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    final star = find.byTooltip('4 stars');
    if (star.evaluate().isNotEmpty) {
      await tester.ensureVisible(star.first);
      await tester.tap(star.first);
      await tester.pumpAndSettle();
      await _save(tester, 'customer_rate_sheet');
    }
  });

  shot('customer: home, dark', (tester) async {
    await pump(tester, 'customer', customer(), dark: true);
    await _save(tester, 'customer_home_dark');
  });

  shot('owner: every route', (tester) async {
    final cache = CacheDb(NativeDatabase.memory());
    addTearDown(cache.close);
    final c = await pump(tester, 'owner', owner(cache));
    for (final r in ownerRoutes) {
      c.read(routerProvider).go(r);
      await tester.pumpAndSettle();
      await _save(tester, 'owner_${_slug(r)}');
    }
    // Pushed screens and sheets.
    c.read(routerProvider).go('/dashboard');
    await tester.pumpAndSettle();
    final ratings = find.byType(RatingsCard);
    if (ratings.evaluate().isNotEmpty) {
      await tester.ensureVisible(ratings);
      await tester.tap(ratings);
      await tester.pumpAndSettle();
      await _save(tester, 'owner_ratings_screen');
      Navigator.of(tester.element(find.byType(RatingsScreen))).pop();
      await tester.pumpAndSettle();
    }
    final due = find.byType(DueCard);
    if (due.evaluate().isNotEmpty) {
      await tester.ensureVisible(due);
      await tester.tap(due);
      await tester.pumpAndSettle();
      await _save(tester, 'owner_due_screen');
    }
    c.read(routerProvider).go('/catalogue/addons');
    await tester.pumpAndSettle();
    final add = find.byType(FloatingActionButton);
    if (add.evaluate().isNotEmpty) {
      await tester.tap(add.first);
      await tester.pumpAndSettle();
      await _save(tester, 'owner_addon_form');
    }
  });

  shot('staff: their routes', (tester) async {
    final cache = CacheDb(NativeDatabase.memory());
    addTearDown(cache.close);
    final c = await pump(tester, 'staff', owner(cache));
    for (final r in ['/day', '/customers', '/more']) {
      c.read(routerProvider).go(r);
      await tester.pumpAndSettle();
      await _save(tester, 'staff_${_slug(r)}');
    }
  });

  shot('join: every step', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('capture'),
        child: ProviderScope(
          overrides: [
            crayApiProvider.overrideWithValue(
              FakeCrayApi(salon: fakeSalon(displayName: 'Studio Nine Unisex Family Salon')),
            ),
            deviceKeyProvider.overrideWithValue('capture-device'),
            appLinkStreamProvider.overrideWithValue(const Stream.empty()),
          ],
          child: const MediaQuery(data: MediaQueryData(size: Size(360, 740)), child: CraySalonApp()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(tester.element(find.byType(CraySalonApp)));
    final join = c.read(joinControllerProvider.notifier);
    await _save(tester, 'join_1_code');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await _save(tester, 'join_1_code_scrolled');
    await join.submitCode('CRAY-22335S');
    await tester.pumpAndSettle();
    await _save(tester, 'join_2_confirm');
    join.confirmSalon();
    await tester.pumpAndSettle();
    await _save(tester, 'join_3_phone');
    join.markNoticeRead();
    join.setNoticeAccepted(true);
    join.setAdult(true);
    await join.submitPhone('9812344821');
    await tester.pumpAndSettle();
    await _save(tester, 'join_4_otp');
    await join.submitOtp('573649');
    await tester.pumpAndSettle();
    await _save(tester, 'join_5_welcome');
  });
}
