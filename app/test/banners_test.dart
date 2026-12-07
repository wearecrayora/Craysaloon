import 'dart:convert';

import 'package:craysalon/app/providers.dart';
import 'package:craysalon/core/platform/image_pick.dart';
import 'package:craysalon/domain/banners/banners.dart';
import 'package:craysalon/domain/join/cray_api.dart';
import 'package:craysalon/features/banners/banners_providers.dart';
import 'package:craysalon/features/banners/banners_screen.dart';
import 'package:craysalon/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The owner's banners (0121): the size is said before anything is chosen, a
/// picture of the wrong shape is warned about, and what is saved is what the
/// customer's home then shows.
void main() {
  // A 1 x 1 PNG: far from 1200 x 500, so the editor must say it will crop.
  final tinyPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  Future<FakeBannersApi> pump(WidgetTester tester, {List<SalonBanner> banners = const []}) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = FakeBannersApi()..list = [...banners];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The owner: only the owner or a manager is offered "Add" (AN-3).
          sessionProvider.overrideWithValue(const AppSession(appRole: 'owner', salonId: 's-1')),
          bannersApiProvider.overrideWithValue(api),
          imagePickProvider.overrideWithValue(_Pick(tinyPng)),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: BannersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('the size to upload is said before anything is chosen', (tester) async {
    await pump(tester);
    expect(find.text('Upload 1200 × 500 pixels'), findsOneWidget);
    expect(find.textContaining('12:5'), findsOneWidget);
  });

  testWidgets('an owner adds a banner: picked, warned about its shape, uploaded, saved',
      (tester) async {
    final api = await pump(tester);
    await tester.tap(find.text('Add banner'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tap to choose a picture'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.textContaining('This picture is 1 × 1'), findsOneWidget,
        reason: 'a picture far from 12:5 is said to be cropped');

    await tester.enterText(find.byType(TextField), 'Diwali looks');
    await tester.tap(find.text('Save banner'));
    await tester.pumpAndSettle();

    expect(api.uploaded, 1);
    expect(api.list.single.title, 'Diwali looks');
    expect(api.list.single.action, BannerAction.book, reason: 'Book is the default action');
    expect(find.text('Showing · Diwali looks'), findsOneWidget);
  });

  testWidgets('saving without a picture says to choose one', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Add banner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save banner'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a picture first.'), findsOneWidget);
  });

  testWidgets('five is the most; the add button goes', (tester) async {
    await pump(tester, banners: [
      for (var i = 0; i < 5; i++)
        SalonBanner(id: 'b$i', imageUrl: 'https://example.invalid/$i.jpg'),
    ]);
    expect(find.text('Add banner'), findsNothing);
    await tester.scrollUntilVisible(find.textContaining('the most there can be'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('the most there can be'), findsOneWidget);
  });
}

class _Pick implements ImagePick {
  _Pick(this.bytes);

  final List<int> bytes;

  @override
  Future<List<int>?> pickBanner() async => bytes;
}

class FakeBannersApi implements BannersApi {
  List<SalonBanner> list = [];
  int uploaded = 0;

  @override
  Future<List<SalonBanner>> banners() async => list;

  @override
  Future<String> uploadBannerImage(List<int> bytes) async {
    uploaded++;
    return 'https://craysalon-join.crayoratech.workers.dev/brand/banners/salon-a/${'a' * 64}.png';
  }

  @override
  Future<BannerRefusal?> saveBanner({
    String? id,
    required String imageUrl,
    String? title,
    BannerAction action = BannerAction.none,
    bool active = true,
    DateTime? startsAt,
    DateTime? endsAt,
  }) async {
    list = [
      ...list.where((b) => b.id != id),
      SalonBanner(
        id: id ?? 'new-${list.length}',
        imageUrl: imageUrl,
        title: title,
        action: action,
        active: active,
        startsAt: startsAt,
        endsAt: endsAt,
      ),
    ];
    return null;
  }

  @override
  Future<void> deleteBanner(String id) async => list.removeWhere((b) => b.id == id);

  @override
  Future<void> moveBanner(String id, int step) async {}
}
