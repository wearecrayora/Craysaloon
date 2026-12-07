import 'package:craysalon/core/platform/external_link.dart';
import 'package:craysalon/domain/dashboard/growth.dart';
import 'package:craysalon/features/dashboard/growth_widgets.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Who is due, and what earns (0127).
///
///   * the due list says WHY each customer is on it, in words as well as a
///     fixed status colour, and a tap on Call dials them
///   * where nothing can dial, the number stays on screen - it is the point
///   * the insights show revenue AND tips by stylist, and win-backs sent
///     beside the ones that came back
void main() {
  final due = [
    DueCustomer(
      id: 'c1', name: 'Hari', phone: '9722200008',
      lastVisitAt: DateTime(2026, 11, 1), dueOn: DateTime(2026, 12, 1),
      daysOverdue: 6, state: 'due', visits: 4,
    ),
    DueCustomer(
      id: 'c2', name: 'Esha', phone: null,
      lastVisitAt: DateTime(2026, 11, 12), dueOn: DateTime(2026, 12, 12),
      daysOverdue: 0, state: 'soon', visits: 2,
    ),
    DueCustomer(
      id: 'c3', name: 'Asha', phone: '+919722200001',
      lastVisitAt: DateTime(2026, 9, 1), dueOn: DateTime(2026, 10, 1),
      daysOverdue: 67, state: 'lapsed', visits: 9,
    ),
  ];

  Future<void> pump(WidgetTester tester, Widget child, _FakeGrowth api) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [growthApiProvider.overrideWithValue(api)],
        child: MaterialApp(
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the due list says why, and Call dials the customer', (tester) async {
    final link = _FakeLink(true);
    await pump(tester, DueScreen(link: link), _FakeGrowth(due));

    expect(find.text('Hari'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Lapsed'), findsOneWidget);
    // Esha has no number on record: no Call button for her.
    expect(find.byTooltip('Call'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Call').first);
    await tester.pumpAndSettle();
    expect(link.opened.single.toString(), 'tel:+919722200008');
  });

  testWidgets('where nothing can dial, the number stays on screen', (tester) async {
    final link = _FakeLink(false);
    await pump(tester, DueScreen(link: link), _FakeGrowth(due));

    await tester.tap(find.byTooltip('Call').last);
    await tester.pump();
    expect(find.textContaining('+919722200001'), findsOneWidget);
  });

  testWidgets('insights: revenue and tips by stylist, win-backs sent and returned',
      (tester) async {
    await pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: InsightsSection(winBack: true))),
      _FakeGrowth(due),
    );

    expect(find.text('Meera'), findsOneWidget);
    expect(find.text('₹5,000'), findsOneWidget);
    expect(find.text('3 visits · tips ₹500'), findsOneWidget);
    expect(find.text('Not assigned'), findsOneWidget);
    expect(find.text('1 of 4'), findsOneWidget);
    expect(find.text('5 sent · 2 came back'), findsOneWidget);
  });
}

class _FakeLink implements ExternalLink {
  _FakeLink(this.works);

  final bool works;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return works;
  }
}

class _FakeGrowth implements GrowthApi {
  _FakeGrowth(this.due);

  final List<DueCustomer> due;

  @override
  Future<List<DueCustomer>> dueCustomers() async => due;

  @override
  Future<Insights> insights({int days = 30}) async => const Insights(
        days: 30,
        byStylist: [
          StylistRow(name: 'Meera', visits: 3, revenuePaise: 500000, tipsPaise: 50000),
          StylistRow(name: '', visits: 1, revenuePaise: 30000, tipsPaise: 0),
        ],
        topServices: [ItemRow(name: 'Haircut', count: 3, revenuePaise: 150000)],
        topAddOns: [ItemRow(name: 'Head massage', count: 1, revenuePaise: 20000)],
        visits: 4,
        visitsWithAddOn: 1,
        topCustomers: [ItemRow(name: 'Gita', count: 2, revenuePaise: 100000)],
        winBackSent: 5,
        winBackReturned: 2,
      );

  @override
  Future<WinBackRefusal?> setWinBack(String? offer, int days) async => null;
}
