import 'dart:math' as math;

import 'package:eodaego/core/widgets/route_arrows.dart';
import 'package:flutter/painting.dart' show Offset;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('routeArrows', () {
    const path = [Offset(0, 0), Offset(100, 0), Offset(100, 100)];

    test('puts_one_arrow_at_the_middle_of_each_segment_pointing_forward', () {
      final arrows = routeArrows(path);

      expect(arrows.length, 2);
      expect(arrows[0].at, const Offset(50, 0));
      expect(arrows[0].angle, 0); // 오른쪽으로 간다
      expect(arrows[1].at, const Offset(100, 50));
      expect(arrows[1].angle, closeTo(math.pi / 2, 1e-9)); // 아래로 간다
    });

    test('points_backward_when_the_route_runs_the_other_way', () {
      final arrows = routeArrows(const [Offset(100, 0), Offset(0, 0)]);

      expect(arrows.single.angle.abs(), closeTo(math.pi, 1e-9));
    });

    test('shows_only_arrows_the_line_has_reached', () {
      // 전체 200 중 절반(100)까지 그었다 — 첫 구간 중간(50)만 닿았다.
      expect(routeArrows(path, progress: .5).length, 1);
      expect(routeArrows(path, progress: 0), isEmpty);
      expect(routeArrows(path, progress: 1).length, 2);
    });

    test('skips_segments_shorter_than_minimum', () {
      expect(routeArrows(path, minSegment: 101), isEmpty);
      expect(routeArrows(path, minSegment: 100).length, 2);
    });

    test('ignores_zero_length_segments_and_single_points', () {
      expect(routeArrows(const [Offset(5, 5), Offset(5, 5)]), isEmpty);
      expect(routeArrows(const [Offset(5, 5)]), isEmpty);
    });

    test('repeats_along_long_segments_and_keeps_clear_of_both_ends', () {
      const line = [Offset(0, 0), Offset(200, 0)];
      final arrows = routeArrows(line, spacing: 40, endMargin: 20);

      // 쓸 수 있는 길이 160 → 40 간격이면 4개, 각 토막 한가운데.
      expect(arrows.map((a) => a.at.dx), [40, 80, 120, 160]);
      expect(arrows.every((a) => a.angle == 0), isTrue);
    });

    test('draws_no_arrow_on_a_segment_swallowed_by_its_end_margins', () {
      const line = [Offset(0, 0), Offset(30, 0)];

      expect(routeArrows(line, spacing: 40, endMargin: 20), isEmpty);
    });

    test('reveals_repeated_arrows_as_progress_grows', () {
      const line = [Offset(0, 0), Offset(200, 0)];

      expect(
        routeArrows(line, spacing: 40, endMargin: 20, progress: .5).length,
        2,
      );
      expect(
        routeArrows(line, spacing: 40, endMargin: 20, progress: 0),
        isEmpty,
      );
    });
  });
}
