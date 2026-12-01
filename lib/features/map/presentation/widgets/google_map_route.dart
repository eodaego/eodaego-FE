import 'dart:math' as math;
import 'dart:ui';

import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/widgets/route_arrows.dart';
import '../../../course/domain/entities/course_entity.dart';
import '../park_map_data.dart';

/// 실제 지도 위 경로의 화살표 하나 — 위치와 가는 방향(북쪽 기준 시계 방향, 도).
typedef GoogleRouteArrow = ({LatLng at, double bearing});

/// 입구 → 장소들(방문 순서) → 출구의 위경도. 좌표를 모르는 장소는 뺀다.
///
/// 코스 응답에는 문 좌표가 없어 앱이 가진 출입문 좌표를 쓴다.
List<LatLng> courseRouteLatLngs(CourseEntity course) {
  final entrance = parkGateGeographicPositions[course.entrance];
  final exit = parkGateGeographicPositions[course.exit];
  return [
    ?entrance,
    for (final place in course.places)
      if (place.latitude != null && place.longitude != null)
        LatLng(place.latitude!, place.longitude!),
    ?exit,
  ];
}

const _metersPerDegreeLat = 110574.0;

/// [points]를 이은 선 위에 [spacingMeters]마다 찍을 방향 화살표.
///
/// 위경도를 공원 기준 평면(미터)으로 펴서 [routeArrows]와 같은 규칙으로 놓는다.
/// 공원은 가로세로 1km 안팎이라 이 근사의 오차는 화살표 위치에 영향이 없다.
List<GoogleRouteArrow> googleRouteArrows(
  List<LatLng> points, {
  double spacingMeters = 250,
  double endMarginMeters = 40,
}) {
  if (points.length < 2) return const [];
  final origin = points.first;
  final metersPerDegreeLng =
      111320.0 * math.cos(origin.latitude * math.pi / 180);
  // 화면 좌표처럼 y가 아래로 늘어나게 북쪽을 뒤집는다.
  Offset toPlane(LatLng p) => Offset(
    (p.longitude - origin.longitude) * metersPerDegreeLng,
    -(p.latitude - origin.latitude) * _metersPerDegreeLat,
  );

  return [
    for (final arrow in routeArrows(
      points.map(toPlane).toList(),
      spacing: spacingMeters,
      endMargin: endMarginMeters,
    ))
      (
        at: LatLng(
          origin.latitude - arrow.at.dy / _metersPerDegreeLat,
          origin.longitude + arrow.at.dx / metersPerDegreeLng,
        ),
        // 평면 각도(오른쪽 0, 아래로 +)를 나침반 방위(북 0, 시계 방향)로 바꾼다.
        bearing: ((arrow.angle * 180 / math.pi) + 90) % 360,
      ),
  ];
}
