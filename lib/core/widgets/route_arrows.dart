import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// 경로 선 위에 찍을 화살표 하나 — 위치와 가는 방향(라디안, 오른쪽이 0).
typedef RouteArrow = ({Offset at, double angle});

/// [points]를 이은 선의 각 구간 한가운데에 놓을 화살표들.
///
/// [progress](0~1)까지 그려진 부분만 돌려준다 — 선이 그어지는 움직임과 함께
/// 화살표가 하나씩 나타난다. [minSegment]보다 짧은 구간은 화살표가 선을 덮어
/// 버리므로 건너뛴다.
///
/// [spacing]을 주면 긴 구간에는 그 간격마다 화살표를 반복해 찍는다(구간 양 끝은
/// 마커가 덮으므로 [endMargin]만큼 비운다). 안 주면 구간마다 한가운데 하나다.
List<RouteArrow> routeArrows(
  List<Offset> points, {
  double progress = 1,
  double minSegment = 0,
  double? spacing,
  double endMargin = 0,
}) {
  if (points.length < 2) return const [];
  var total = 0.0;
  for (var i = 1; i < points.length; i++) {
    total += (points[i] - points[i - 1]).distance;
  }
  final reached = total * progress;
  final arrows = <RouteArrow>[];
  var walked = 0.0;
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    final length = (b - a).distance;
    if (length >= minSegment && length > 0) {
      final usable = length - 2 * endMargin;
      final count = spacing == null
          ? 1
          : usable <= 0
          ? 0
          : math.max(1, (usable / spacing).round());
      final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
      for (var k = 0; k < count; k++) {
        // 마커가 덮는 양 끝을 뺀 가운데 토막을 count등분해 각 토막의 한가운데에 둔다.
        final along = spacing == null
            ? length / 2
            : endMargin + usable * (k + .5) / count;
        if (walked + along > reached) continue;
        arrows.add((at: Offset.lerp(a, b, along / length)!, angle: angle));
      }
    }
    walked += length;
  }
  return arrows;
}

/// [arrows]를 [size] 크기의 삼각형으로 그린다. 지도 위에서 보이도록 흰 테두리를 둔다.
void paintRouteArrows(
  Canvas canvas,
  List<RouteArrow> arrows, {
  required double size,
  Color color = AppColors.primaryDark,
}) {
  final fill = Paint()..color = color;
  final outline = Paint()
    ..color = AppColors.surface
    ..style = PaintingStyle.stroke
    ..strokeWidth = size * .22
    ..strokeJoin = StrokeJoin.round;
  for (final arrow in arrows) {
    canvas.save();
    canvas.translate(arrow.at.dx, arrow.at.dy);
    canvas.rotate(arrow.angle);
    final path = Path()
      ..moveTo(size * .7, 0)
      ..lineTo(-size * .5, -size * .6)
      ..lineTo(-size * .2, 0)
      ..lineTo(-size * .5, size * .6)
      ..close();
    canvas.drawPath(path, outline);
    canvas.drawPath(path, fill);
    canvas.restore();
  }
}
