import 'package:craysalon/app/providers.dart';
import 'package:craysalon/domain/join/cray_api.dart';
import 'package:craysalon/domain/salon/staff_logins.dart';
import 'package:craysalon/features/owner/logins_screen.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:craysalon/core/ui/code_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 0106: the owner adds and switches off their own staff's logins, and every
/// refusal is a sentence they can act on - none names another salon.
class FakeLogins implements StaffLoginsApi {
  final List<StaffLogin> logins = [
    const StaffLogin(id: 'u-owner', role: LoginRole.owner, name: 'Sunita Rao', phoneLast4: '4821', active: true, signedIn: true),
    const StaffLogin(id: 'u-priya', role: LoginRole.staff, name: 'Priya', phoneLast4: '1051', active: true, signedIn: false),
  ];
  LoginRefusal? refuseAdd;
  final List<(String, bool)> switched = [];

  @override
  Future<List<StaffLogin>> staffLogins() async => List.of(logins);

  /// What the staff member's phone received. 0126: nothing exists until it is typed back.
  final String goodCode = '482913';
  ({String name, String phone, LoginRole role})? pending;
  int sends = 0;

  @override
  Future<StaffCodeResult> sendStaffCode({required String name, required String phone, required LoginRole role}) async {
    if (refuseAdd != null) return StaffCodeResult.refused(refuseAdd!);
    sends++;
    pending = (name: name, phone: phone, role: role);
    return const StaffCodeResult.sent('challenge-1', 120);
  }

  @override
  Future<LoginOutcomeResult> confirmStaffCode({required String challengeId, required String code}) async {
    if (code != goodCode) return const LoginOutcomeResult.refused(LoginRefusal.wrongCode);
    final p = pending!;
    logins.add(StaffLogin(id: 'u-new', role: p.role, name: p.name, phoneLast4: p.phone.substring(p.phone.length - 4), active: true, signedIn: false));
    return const LoginOutcomeResult.ok();
  }

  @override
  Future<LoginOutcomeResult> setStaffLoginActive(String id, {required bool active}) async {
    switched.add((id, active));
    final i = logins.indexWhere((l) => l.id == id);
    final l = logins[i];
    logins[i] = StaffLogin(id: l.id, role: l.role, name: l.name, phoneLast4: l.phoneLast4, active: active, signedIn: l.signedIn);
    return const LoginOutcomeResult.ok();
  }
}

void main() {
  Future<void> pump(WidgetTester tester, FakeLogins api) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionProvider.overrideWithValue(
          const AppSession(appRole: 'owner', salonId: '11111111-0000-4000-8000-000000000001'),
        ),
        staffLoginsApiProvider.overrideWithValue(api),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: LoginsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> addPerson(WidgetTester tester, String name, String phone) async {
    await tester.tap(find.text('Add a login'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
    await tester.enterText(find.widgetWithText(TextField, 'Their mobile number'), phone);
    await tester.tap(find.widgetWithText(FilledButton, 'Send them a code'));
    // The countdown ticks every second; pump, never settle, while it runs.
    await tester.pump();
    await tester.pump();
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    // The boxes are drawn; the one real field lies over them.
    await tester.enterText(
      find.descendant(of: find.byType(CodeBoxes), matching: find.byType(TextField)),
      code,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('the owner sees who can sign in - numbers by their last four only', (tester) async {
    await pump(tester, FakeLogins());
    expect(find.text('Who can sign in'), findsOneWidget);
    expect(find.text('Sunita Rao'), findsOneWidget);
    expect(find.textContaining('••••1051'), findsOneWidget);
    expect(find.text('Not signed in yet'), findsOneWidget);
  });

  testWidgets('and adds a stylist once they read out the code - then they appear', (tester) async {
    final api = FakeLogins();
    await pump(tester, api);
    await addPerson(tester, 'Ravi', '9810501061');
    expect(api.sends, 1);
    expect(find.textContaining('••••1061'), findsOneWidget, reason: 'the owner sees where the code went');
    expect(api.logins.where((l) => l.name == 'Ravi'), isEmpty, reason: 'nothing exists before the code');
    await typeCode(tester, api.goodCode);
    expect(find.text('Ravi can now sign in'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
  });

  testWidgets('a wrong code adds nobody, and says so', (tester) async {
    final api = FakeLogins();
    await pump(tester, api);
    await addPerson(tester, 'Ravi', '9810501061');
    await typeCode(tester, '111111');
    expect(find.textContaining("didn't match"), findsOneWidget);
    expect(api.logins.where((l) => l.name == 'Ravi'), isEmpty);
  });

  testWidgets('a number already in use says so - and names no salon', (tester) async {
    final api = FakeLogins()..refuseAdd = LoginRefusal.numberInUse;
    await pump(tester, api);
    await addPerson(tester, 'Ravi', '9810501061');
    expect(find.textContaining('already signs in to a salon'), findsOneWidget);
  });

  testWidgets('a stylist who leaves is switched off; the owner has no switch', (tester) async {
    final api = FakeLogins();
    await pump(tester, api);
    expect(find.byType(Switch), findsOneWidget, reason: 'one switch: Priya\'s, never the owner\'s');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(api.switched, [('u-priya', false)]);
    expect(find.text('Switched off'), findsOneWidget);
  });
}
