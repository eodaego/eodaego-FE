import 'package:eodaego/core/constants/dogam_category.dart';
import 'package:eodaego/core/providers/selected_course_provider.dart';
import 'package:eodaego/features/auth/domain/entities/auth_result_entity.dart';
import 'package:eodaego/features/auth/presentation/providers/auth_provider.dart';
import 'package:eodaego/features/collection/domain/entities/catalog_summary_entity.dart';
import 'package:eodaego/features/collection/presentation/providers/catalog_provider.dart';
import 'package:eodaego/features/course/domain/entities/course_entity.dart';
import 'package:eodaego/features/home/presentation/pages/home_page.dart';
import 'package:eodaego/features/weather/presentation/providers/weather_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  Future<AuthResultEntity?> build() async => null;
}

CoursePlaceEntity _place(
  int order,
  String name, {
  String? catalogItemId,
  bool collected = false,
}) => CoursePlaceEntity(
  visitOrder: order,
  name: name,
  category: DogamCategory.animal,
  catalogItemId: catalogItemId,
  collected: collected,
);

CourseEntity _course(List<CoursePlaceEntity> places) => CourseEntity(
  id: 'c1',
  title: '동물 만나러 가는 길',
  tagLabels: const [],
  estimatedDurationMinutes: 120,
  entrance: null,
  exit: null,
  favorite: false,
  places: places,
);

Widget _wrap({CourseEntity? course, int collected = 9, int total = 24}) =>
    ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(_TestAuthNotifier.new),
        selectedCourseProvider.overrideWith((ref) => course),
        catalogSummaryProvider.overrideWith(
          (ref) async => CatalogSummaryEntity(
            totalCount: total,
            collectedCount: collected,
            collectionRate: collected / total * 100,
            collectedByCategory: const {},
          ),
        ),
        currentWeatherProvider.overrideWith(
          (ref) => Future.error(StateError('날씨 없음')),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(393, 852),
        builder: (context, _) => const MaterialApp(home: HomePage()),
      ),
    );

void _useDesignViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('HomePage 진행 안내', () {
    testWidgets('코스를 하나라도 담았으면 이어서 하기와 다음 장소를 보여준다', (tester) async {
      _useDesignViewport(tester);
      await tester.pumpWidget(
        _wrap(
          course: _course([
            _place(1, '맹수마을', catalogItemId: 'a'),
            _place(2, '바다동물관'), // 구경만 하는 곳 — 세지 않는다
            _place(3, '음악분수', catalogItemId: 'b', collected: true),
            _place(4, '꼬마동물마을', catalogItemId: 'c'),
          ]),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('하던 코스가 있어요'), findsOneWidget);
      expect(find.text('1곳 담았어요 · 다음은 맹수마을'), findsOneWidget);
      expect(find.text('이어서 탐험하기'), findsOneWidget);
      expect(find.text('코스 보기'), findsNothing);
    });

    testWidgets('하나도 안 담았으면 처음 보는 코스 문구를 유지한다', (tester) async {
      _useDesignViewport(tester);
      await tester.pumpWidget(
        _wrap(course: _course([_place(1, '맹수마을', catalogItemId: 'a')])),
      );
      await tester.pumpAndSettle();

      expect(find.text('오늘은 이 코스 어때요?'), findsOneWidget);
      expect(find.text('0곳 담았어요 · 다음은 맹수마을'), findsOneWidget);
      expect(find.text('코스 보기'), findsOneWidget);
    });

    testWidgets('도감 카드가 개수와 다음 목표를 보여준다', (tester) async {
      _useDesignViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      expect(find.text('9개 모았어요'), findsOneWidget);
      expect(find.text('9 / 24'), findsOneWidget);
      expect(find.text('1개만 더 모으면 10개예요'), findsOneWidget);
    });

    testWidgets('도감을 다 채우면 다음 목표 문구를 그리지 않는다', (tester) async {
      _useDesignViewport(tester);
      await tester.pumpWidget(_wrap(collected: 24));
      await tester.pumpAndSettle();

      expect(find.text('24개 모았어요'), findsOneWidget);
      expect(find.textContaining('개만 더 모으면'), findsNothing);
    });
  });
}
