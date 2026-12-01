import 'package:eodaego/core/utils/dogam_goal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('nextDogamGoal', () {
    test('returns_next_multiple_of_ten_when_below_total', () {
      expect(nextDogamGoal(0, 24), 10);
      expect(nextDogamGoal(9, 24), 10);
      expect(nextDogamGoal(10, 24), 20); // 10개를 채운 순간 다음 목표로 넘어간다
      expect(nextDogamGoal(19, 24), 20);
    });

    test('caps_goal_at_total', () {
      expect(nextDogamGoal(20, 24), 24);
      expect(nextDogamGoal(22, 24), 24);
    });

    test('returns_null_when_nothing_left_or_catalog_empty', () {
      expect(nextDogamGoal(24, 24), isNull);
      expect(nextDogamGoal(0, 0), isNull);
    });
  });
}
