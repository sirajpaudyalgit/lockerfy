// Unit test for the text-formatting helpers.
// Run it with: flutter test

import 'package:flutter_test/flutter_test.dart';
import 'package:lockerfy/utils/format.dart';

void main() {
  test('formats time, duration and countdown', () {
    expect(fmtTime(DateTime(2026, 1, 1, 14, 0)), '2:00 PM');
    expect(fmtDuration(1), '1 hour');
    expect(fmtDuration(4), '4 hours');
    expect(fmtCountdown(const Duration(hours: 3, minutes: 42, seconds: 18)), '03:42:18');
  });
}