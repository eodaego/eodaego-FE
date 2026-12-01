import 'dart:ui';

import '../../features/course/domain/entities/course_entity.dart';
import '../../features/map/presentation/park_map_data.dart';

/// 약도 위 경로의 한 점 — 장소이거나 출입문이다.
class CourseRouteStop {
  const CourseRouteStop(this.position, {this.place, this.gate});

  /// `map_v6.jpg` 전체 크기를 기준으로 정규화한 위치(0~1).
  final Offset position;
  final CoursePlaceEntity? place;

  /// 출입문이면 마커에 적을 글자('입'·'출'·'↕'). 마커를 그리지 않는 끝점은 null.
  final String? gate;
}

/// 입구 → 장소들(방문 순서) → 출구 순서의 약도 경로 점들. 좌표를 모르는 곳은 뺀다.
///
/// 같은 문으로 들어와 나가면 입구가 '↕' 하나로 합쳐 보이고, 출구 점은 선만
/// 잇는다(마커 없음) — 지도 탭 마커 규칙과 같다.
List<CourseRouteStop> courseRouteStops(CourseEntity course) {
  final stops = <CourseRouteStop>[];
  final entrance = course.entrance;
  final entrancePosition = parkGateSchematicPositions[entrance];
  if (entrancePosition != null) {
    stops.add(
      CourseRouteStop(
        entrancePosition,
        gate: entrance == course.exit ? '↕' : '입',
      ),
    );
  }
  for (final place in course.places) {
    final p = parkFacilitySchematicPositions[place.name];
    if (p != null) stops.add(CourseRouteStop(p, place: place));
  }
  final exit = course.exit;
  final exitPosition = parkGateSchematicPositions[exit];
  if (exitPosition != null) {
    stops.add(
      CourseRouteStop(exitPosition, gate: entrance == exit ? null : '출'),
    );
  }
  return stops;
}
