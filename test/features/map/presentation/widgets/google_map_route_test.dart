import 'package:eodaego/core/constants/dogam_category.dart';
import 'package:eodaego/features/course/domain/entities/course_entity.dart';
import 'package:eodaego/features/course/domain/entities/course_options.dart';
import 'package:eodaego/features/map/presentation/widgets/google_map_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

CoursePlaceEntity _place(int n, {double? lat, double? lng}) =>
    CoursePlaceEntity(
      visitOrder: n,
      name: '장소$n',
      category: DogamCategory.animal,
      latitude: lat,
      longitude: lng,
    );

CourseEntity _course(List<CoursePlaceEntity> places) => CourseEntity(
  id: 'c',
  title: 't',
  tagLabels: const [],
  estimatedDurationMinutes: 60,
  entrance: ParkGate.mainGate,
  exit: ParkGate.southGate,
  favorite: false,
  places: places,
);

void main() {
  group('courseRouteLatLngs', () {
    test('runs_entrance_then_places_in_order_then_exit', () {
      final points = courseRouteLatLngs(
        _course([
          _place(1, lat: 37.548, lng: 127.082),
          _place(2, lat: 37.546, lng: 127.083),
        ]),
      );

      expect(points.length, 4);
      expect(points.first, const LatLng(37.548042, 127.074766)); // 정문
      expect(points[1], const LatLng(37.548, 127.082));
      expect(points[2], const LatLng(37.546, 127.083));
      expect(points.last, const LatLng(37.544401, 127.080086)); // 남문
    });

    test('skips_places_without_coordinates', () {
      final points = courseRouteLatLngs(
        _course([_place(1), _place(2, lat: 37.546, lng: 127.083)]),
      );

      expect(points.length, 3);
    });
  });

  group('googleRouteArrows', () {
    test('bearing_follows_compass_direction_of_travel', () {
      const o = LatLng(37.5, 127.0);
      double bearing(LatLng to) => googleRouteArrows(
        [o, to],
        spacingMeters: 1000,
        endMarginMeters: 0,
      ).single.bearing;

      expect(bearing(const LatLng(37.502, 127.0)), closeTo(0, .5)); // 북
      expect(bearing(const LatLng(37.5, 127.003)), closeTo(90, .5)); // 동
      expect(bearing(const LatLng(37.498, 127.0)), closeTo(180, .5)); // 남
      expect(bearing(const LatLng(37.5, 126.997)), closeTo(270, .5)); // 서
    });

    test('places_arrows_between_the_two_points_and_off_the_ends', () {
      const a = LatLng(37.5, 127.0);
      const b = LatLng(37.5, 127.01); // 동쪽으로 약 880m
      final arrows = googleRouteArrows([a, b]);

      expect(arrows.length, greaterThan(1));
      for (final arrow in arrows) {
        expect(arrow.at.longitude, greaterThan(a.longitude));
        expect(arrow.at.longitude, lessThan(b.longitude));
        expect(arrow.at.latitude, closeTo(37.5, 1e-6));
      }
    });

    test('draws_nothing_for_a_single_point', () {
      expect(googleRouteArrows(const [LatLng(37.5, 127.0)]), isEmpty);
    });
  });
}
