import 'package:eodaego/core/constants/dogam_category.dart';
import 'package:eodaego/core/widgets/course_route_preview.dart';
import 'package:eodaego/features/course/domain/entities/course_entity.dart';
import 'package:eodaego/features/course/domain/entities/course_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(CourseEntity course) => ScreenUtilInit(
  designSize: const Size(393, 852),
  builder: (context, _) => MaterialApp(
    home: Scaffold(body: CourseRoutePreview(course: course)),
  ),
);

CourseEntity _course({
  ParkGate? entrance = ParkGate.mainGate,
  ParkGate? exit = ParkGate.southGate,
  List<CoursePlaceEntity> places = const [],
}) => CourseEntity(
  id: 'c',
  title: 't',
  tagLabels: const [],
  estimatedDurationMinutes: 60,
  entrance: entrance,
  exit: exit,
  favorite: false,
  places: places,
);

CoursePlaceEntity _place(int n, String name, {bool collected = false}) =>
    CoursePlaceEntity(
      visitOrder: n,
      name: name,
      category: DogamCategory.animal,
      collected: collected,
    );

void main() {
  group('CourseRoutePreview', () {
    testWidgets('draws_number_for_open_stop_and_check_for_collected_stop', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          _course(
            places: [_place(1, '맹수마을'), _place(2, '바다동물관', collected: true)],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsNothing); // 담은 곳은 번호 대신 체크
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('skips_stops_without_schematic_position', (tester) async {
      await tester.pumpWidget(
        _wrap(_course(places: [_place(1, '맹수마을'), _place(2, '없는 장소')])),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('draws_nothing_when_fewer_than_two_points_are_known', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(_course(entrance: null, exit: null, places: [_place(1, '맹수마을')])),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AspectRatio), findsNothing);
    });

    testWidgets('does_not_throw_when_every_point_sits_on_the_same_spot', (
      tester,
    ) async {
      // 같은 문으로 들어와 같은 문으로 나가고 장소는 위치를 모르는 경우는 점이
      // 2개(입구·출구)로 같은 자리다 — 길이 0 선이 예외를 내면 안 된다.
      await tester.pumpWidget(_wrap(_course(exit: ParkGate.mainGate)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('marks_entrance_and_exit_gates_with_ip_and_chul', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(_course(places: [_place(1, '맹수마을')])));
      await tester.pumpAndSettle();

      expect(find.text('입'), findsOneWidget);
      expect(find.text('출'), findsOneWidget);
    });

    testWidgets('uses_one_round_trip_marker_when_entrance_equals_exit', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(_course(exit: ParkGate.mainGate, places: [_place(1, '맹수마을')])),
      );
      await tester.pumpAndSettle();

      expect(find.text('↕'), findsOneWidget);
      expect(find.text('입'), findsNothing);
      expect(find.text('출'), findsNothing);
    });
  });
}
