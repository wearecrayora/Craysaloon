import 'package:craysalon/core/ui/code_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The code boxes never draw wider than the space they are given, even while
/// that space is shrinking (Sentry CRAYSALON-APP-2: the boxes animated their
/// width, so when the keyboard opened they kept the old size for a moment and
/// overflowed the row by 5px on a Galaxy A35).
void main() {
  Widget at(double width, TextEditingController c) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: CodeBoxes(
            controller: c,
            label: 'Salon code',
            kind: CodeKind.joinCode,
            prefix: 'CRAY-',
          ),
        ),
      ),
    ),
  );

  testWidgets('no overflow while the width shrinks mid-animation', (
    tester,
  ) async {
    final c = TextEditingController(text: 'AB2');
    addTearDown(c.dispose);

    await tester.pumpWidget(at(400, c));
    await tester.pumpAndSettle();

    // Narrower, then look at the frames in between - where the old code
    // overflowed - not only at the end.
    await tester.pumpWidget(at(300, c));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull, reason: 'frame $i overflowed');
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('six boxes fit a narrow phone with the prefix', (tester) async {
    final c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(at(280, c));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
