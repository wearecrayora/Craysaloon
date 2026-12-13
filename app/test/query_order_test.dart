import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// postgrest-dart's `.order(column)` is DESCENDING unless told otherwise
/// (`ascending = false` is the default). A bare `.order('starts_at')` reads as
/// "earliest first" and is the opposite: the owner's day came out 10:30, 10:30,
/// 10:15, the customer's "next due" was their furthest reminder, and `upcoming`
/// with a limit kept the ten furthest bookings (13 Dec 2026).
///
/// So every `.order(...)` in lib/ must say which way it sorts.
void main() {
  test('every PostgREST order names its direction', () {
    final bare = <String>[];
    final call = RegExp(r"\.order\(\s*'[^']+'\s*\)");
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (call.hasMatch(lines[i])) bare.add('${f.path}:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(bare, isEmpty, reason: 'pass ascending: true or false explicitly');
  });
}
