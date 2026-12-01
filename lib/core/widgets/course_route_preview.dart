import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../features/course/domain/entities/course_entity.dart';
import '../constants/app_colors.dart';
import '../constants/spacing_and_radius.dart';
import '../constants/text_styles.dart';
import '../utils/course_route_stops.dart';
import 'route_arrows.dart';

/// 코스 카드 안의 약도 미리보기 — 입구에서 출구까지 방문 순서대로 선을 긋는다.
///
/// 장소 위치는 지도 탭 약도와 같은 앱 데이터(`parkFacilitySchematicPositions`)를
/// 쓴다. 약도 좌표가 없는 장소는 선과 마커에서 건너뛴다.
/// 담은 장소는 번호 대신 체크로, 아직인 장소는 분류색 번호로 그린다.
class CourseRoutePreview extends StatelessWidget {
  const CourseRoutePreview({super.key, required this.course});

  final CourseEntity course;

  /// `map_v6.jpg` 가로세로 비.
  static const _aspectRatio = 1010 / 619;

  @override
  Widget build(BuildContext context) {
    final stops = courseRouteStops(course);
    if (stops.length < 2) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm.r),
      child: AspectRatio(
        aspectRatio: _aspectRatio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final dot = 24.w;
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/course/map_v6.jpg',
                  fit: BoxFit.fill,
                ),
                // 선이 그어지는 움직임 — 어디서 어디로 가는 코스인지 한눈에 읽힌다.
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeInOut,
                  builder: (context, t, _) => CustomPaint(
                    painter: CourseRoutePainter(
                      points: [for (final s in stops) s.position],
                      progress: t,
                    ),
                  ),
                ),
                for (final s in stops)
                  if (s.place != null || s.gate != null)
                    Positioned(
                      left: s.position.dx * w - dot / 2,
                      top: s.position.dy * h - dot / 2,
                      child: s.place != null
                          ? _StopDot(place: s.place!, size: dot)
                          : _GateDot(label: s.gate!, size: dot),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 약도 위에 코스 경로를 그린다 — 입구에서 출구까지의 선과 진행 방향 화살표.
///
/// [points]는 약도 전체를 0~1로 정규화한 위치다. [progress]까지만 그려서 선이
/// 그어지는 움직임을 만들 수 있다(지도 탭은 1로 고정).
class CourseRoutePainter extends CustomPainter {
  CourseRoutePainter({required this.points, this.progress = 1});

  final List<Offset> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || points.length < 2) return;
    final px = [
      for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
    ];
    final path = Path()..moveTo(px.first.dx, px.first.dy);
    for (final p in px.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    // 모든 점이 한 자리면(같은 문을 드나들고 장소 위치도 같음) 길이가 0이라 그릴 선이 없다.
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // 선만으로는 어느 쪽으로 가는지 읽기 어렵다 — 긴 구간에 방향 화살표를 반복해 찍는다.
    paintRouteArrows(
      canvas,
      routeArrows(px, progress: progress, spacing: 44, endMargin: 20),
      size: 8,
    );
  }

  @override
  bool shouldRepaint(CourseRoutePainter old) =>
      old.progress != progress || !_samePoints(old.points, points);
}

class _StopDot extends StatelessWidget {
  const _StopDot({required this.place, required this.size});

  final CoursePlaceEntity place;
  final double size;

  @override
  Widget build(BuildContext context) {
    final done = place.collected;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: place.category.color,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: done
          ? Icon(
              Icons.check_rounded,
              size: size * .7,
              color: AppColors.onPrimary,
            )
          : Text(
              '${place.visitOrder}',
              style: AppTextStyles.tag12Bold.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
    );
  }
}

bool _samePoints(List<Offset> a, List<Offset> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 출입문 마커 — 지도 탭과 같은 '입'·'출' 글자.
class _GateDot extends StatelessWidget {
  const _GateDot({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: label == '출' ? AppColors.placeDark : AppColors.primaryDark,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: Text(
        label,
        style: AppTextStyles.tag12Bold.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}
