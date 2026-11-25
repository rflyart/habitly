import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/habit_validator.dart';

void main() {
  group('HabitValidator.name', () {
    test('rejects names shorter than two characters', () {
      expect(HabitValidator.name(' A '), isNotNull);
    });

    test('accepts names from two to fifty characters', () {
      expect(HabitValidator.name('Baca'), isNull);
      expect(HabitValidator.name('x' * 50), isNull);
    });

    test('rejects names over fifty characters', () {
      expect(HabitValidator.name('x' * 51), isNotNull);
    });
  });

  test('validates description and at least one scheduled day', () {
    expect(HabitValidator.description('x' * 200), isNull);
    expect(HabitValidator.description('x' * 201), isNotNull);
    expect(HabitValidator.schedule({}), isNotNull);
    expect(HabitValidator.schedule({1, 7}), isNull);
    expect(HabitValidator.schedule({8}), isNotNull);
  });
}
