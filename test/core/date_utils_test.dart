import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/date_utils.dart';

void main() {
  test('uses local calendar day keys without time information', () {
    final date = DateTime(2026, 11, 3, 23, 59);
    expect(HabitDates.key(date), '2026-11-03');
    expect(HabitDates.fromKey('2026-11-03'), DateTime(2026, 11, 3));
  });
}
