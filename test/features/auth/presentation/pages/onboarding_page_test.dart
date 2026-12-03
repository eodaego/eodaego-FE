import 'package:eodaego/core/providers/onboarding_seen_provider.dart';
import 'package:eodaego/core/storage/onboarding_prefs.dart';
import 'package:eodaego/features/auth/presentation/pages/onboarding_page.dart';
import 'package:eodaego/router/route_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [onboardingSeenProvider.overrideWith((ref) => false)],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const OnboardingPage()),
      GoRoute(
        path: RoutePaths.login,
        builder: (_, _) => const Scaffold(body: Text('LOGIN_PAGE')),
      ),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: ScreenUtilInit(
        designSize: const Size(393, 852),
        builder: (context, _) => MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pump();
  return container;
}

Future<void> _drain(WidgetTester tester) async {
  // 장면 타이머와 카메라 이동이 남지 않게 화면을 치운다.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}

void main() {
  testWidgets('starts_on_first_scene_with_next_button_and_skip', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('공원이 통째로\n도감이에요'), findsOneWidget);
    expect(find.text(onboardingNextLabel), findsOneWidget);
    expect(find.text(onboardingSkipLabel), findsOneWidget);
    expect(find.text(onboardingStartLabel), findsNothing);
    await _drain(tester);
  });

  testWidgets('next_button_moves_through_scenes_to_start', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(onboardingNextLabel));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('?가 보이는 곳으로\n가 봐요'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text(onboardingNextLabel));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text(onboardingStartLabel), findsOneWidget);
    expect(find.text(onboardingNextLabel), findsNothing);
    expect(find.text(onboardingSkipLabel), findsNothing);
    await _drain(tester);
  });

  testWidgets('course_scene_shows_one_collected_when_scenes_are_tapped_fast', (
    tester,
  ) async {
    await _pump(tester);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text(onboardingNextLabel));
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(find.text('오늘 갈 코스도\n짜 줘요'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await _drain(tester);
  });

  testWidgets('skip_jumps_to_last_scene', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(onboardingSkipLabel));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(onboardingStartLabel), findsOneWidget);
    expect(find.text(onboardingTagline), findsOneWidget);
    await _drain(tester);
  });

  testWidgets('scenes_advance_by_themselves_after_the_hold_time', (
    tester,
  ) async {
    await _pump(tester);

    await tester.pump(const Duration(milliseconds: 4900));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('?가 보이는 곳으로\n가 봐요'), findsOneWidget);
    await _drain(tester);
  });

  testWidgets('start_marks_seen_and_goes_to_login', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text(onboardingSkipLabel));
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(onboardingSeenProvider), isFalse);

    await tester.tap(find.text(onboardingStartLabel));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(container.read(onboardingSeenProvider), isTrue);
    expect(find.text('LOGIN_PAGE'), findsOneWidget);
    expect(await OnboardingPrefs.loadSeen(), isTrue);
    await _drain(tester);
  });

  testWidgets('replay_close_returns_to_previous_page_without_marking_seen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/replay'),
              child: const Text('MY_PAGE'),
            ),
          ),
        ),
        GoRoute(
          path: '/replay',
          builder: (_, _) => const OnboardingPage(replay: true),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        child: ScreenUtilInit(
          designSize: const Size(393, 852),
          builder: (context, _) => MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.tap(find.text('MY_PAGE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text(onboardingSkipLabel));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(onboardingStartLabel), findsNothing);
    await tester.tap(find.text(onboardingReplayCloseLabel));
    // Let the pop transition finish so the page leaves the tree.
    // 뒤로 가는 화면 전환이 끝나야 소개 화면이 트리에서 빠진다.
    await tester.pumpAndSettle();

    expect(find.text('MY_PAGE'), findsOneWidget);
    expect(find.text(onboardingTagline), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).getBool('onboarding_seen'),
      isNull,
    );
    await _drain(tester);
  });
}
