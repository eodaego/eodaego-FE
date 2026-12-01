import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/spacing_and_radius.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/providers/onboarding_seen_provider.dart';
import '../../../../core/storage/onboarding_prefs.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../router/route_paths.dart';
import '../widgets/onboarding_stage.dart';

// 문구 상수 — ux-writing 검토로 문장이 바뀌면 여기만 고친다.
const onboardingSkipLabel = '건너뛰기';
const onboardingNextLabel = '다음';
const onboardingStartLabel = '시작하기';
const onboardingTagline = '어린이대공원을 탐험하고 도감을 모아요';

/// 장면 하나 — 아래 문구와 카메라 자리. 무대 안의 움직임은 [_OnboardingPageState]가 만든다.
class _Scene {
  const _Scene(this.title, this.body, this.camera);

  final String title;
  final String body;
  final OnboardingCamera camera;
}

const _scenes = <_Scene>[
  _Scene(
    '공원이 통째로\n도감이에요',
    '공원 곳곳에 동물, 식물, 장소 친구가 숨어 있어요',
    OnboardingCamera(tilt: 58, scale: .9, cx: 40, cy: 70),
  ),
  _Scene(
    '?가 보이는 곳으로\n가 봐요',
    '가까이 가면 누가 숨어 있는지 찾을 수 있어요',
    OnboardingCamera(tilt: 48, scale: 1.15, cx: 70, cy: 90),
  ),
  _Scene(
    '네모 안에 넣고\n찰칵 찍어요',
    '동물, 식물, 장소 중에서 골라서 찍어요',
    OnboardingCamera(tilt: 32, scale: 1.6, cx: 50, cy: 115),
  ),
  _Scene(
    '퀴즈를 맞히면\n내 도감에 쏙',
    '틀려도 괜찮아요. 다시 고르면 돼요',
    OnboardingCamera(tilt: 32, scale: 1.6, cx: 50, cy: 115),
  ),
  _Scene(
    '오늘 갈 코스도\n짜 줘요',
    '누구랑 왔는지만 알려 주면 돼요',
    OnboardingCamera(tilt: 58, scale: .9, cx: 0, cy: 80),
  ),
  _Scene(
    '어대GO',
    onboardingTagline,
    OnboardingCamera(tilt: 52, scale: .8, cy: 50),
  ),
];

/// 한 장면이 머무는 시간. 눌러서 먼저 넘길 수 있다.
const _sceneHold = Duration(milliseconds: 4800);

/// 카메라가 다음 자리로 옮겨 가는 시간.
const _cameraMove = Duration(milliseconds: 1300);

/// 첫 실행 소개 — 공원 약도 한 장을 3D로 비추며 앱이 하는 일을 보여준다.
///
/// 경찰과 도둑 튜토리얼처럼 무대는 하나고 카메라만 움직인다. 마지막 장면의
/// '시작하기'는 로그인 화면으로 가고, 소개를 봤다는 걸 기기에 남긴다.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: _cameraMove,
  );

  /// 장면 안에서 시간 맞춰 일어나는 일들. 장면이 바뀌면 모두 취소한다.
  final List<Timer> _timers = [];
  Timer? _auto;

  int _index = 0;
  late OnboardingCamera _from = _scenes.first.camera;
  late OnboardingCamera _to = _scenes.first.camera;

  Offset _kidAt = const Offset(0.0977, 0.4955);
  bool _showKid = false;
  bool _showPins = false;
  bool _showStops = false;
  bool _routeOn = false;
  bool _collected = false;
  bool _bracket = false;
  bool _flash = false;
  bool _quiz = false;
  bool _quizCorrect = false;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enter(0, first: true));
  }

  @override
  void dispose() {
    _cancelAll();
    _move.dispose();
    super.dispose();
  }

  void _cancelAll() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _auto?.cancel();
  }

  void _at(int ms, VoidCallback fn) {
    _timers.add(
      Timer(Duration(milliseconds: ms), () {
        if (mounted) setState(fn);
      }),
    );
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  OnboardingCamera get _camera => OnboardingCamera.lerp(
    _from,
    _to,
    Curves.easeInOut.transform(_move.value),
  );

  void _enter(int index, {bool first = false}) {
    _cancelAll();
    final scene = _scenes[index];
    setState(() {
      _index = index;
      _from = first ? scene.camera : _camera;
      _to = scene.camera;
    });
    if (_reduceMotion) {
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }

    switch (index) {
      case 0:
        setState(() {
          _showPins = true;
          _showStops = false;
          _routeOn = false;
          _collected = false;
          _count = 0;
          _quiz = false;
          _quizCorrect = false;
          _bracket = false;
          _kidAt = const Offset(0.0977, 0.4955);
        });
        _at(2400, () => _showKid = true);
      case 1:
        _at(300, () => _kidAt = onboardingTargetAt);
      case 2:
        _at(700, () => _bracket = true);
        _at(1700, () => _flash = true);
        _at(1800, () => _flash = false);
      case 3:
        setState(() {
          _bracket = false;
          _quiz = true;
        });
        _at(1300, () => _quizCorrect = true);
        _at(2200, () {
          _quiz = false;
          _collected = true;
          _count = 1;
        });
      case 4:
        setState(() {
          _showKid = false;
          _showPins = false;
          _showStops = true;
        });
        _at(700, () => _routeOn = true);
      case 5:
        break;
    }

    if (index < _scenes.length - 1) {
      _auto = Timer(_sceneHold, _next);
    }
  }

  void _next() {
    if (!mounted || _index >= _scenes.length - 1) return;
    _enter(_index + 1);
  }

  Future<void> _finish() async {
    await OnboardingPrefs.markSeen();
    if (!mounted) return;
    ref.read(onboardingSeenProvider.notifier).state = true;
    context.go(RoutePaths.login);
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scenes[_index];
    final last = _index == _scenes.length - 1;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          Expanded(
            flex: 11,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: last ? null : _next,
                    child: AnimatedBuilder(
                      animation: _move,
                      builder: (context, _) => OnboardingStage(
                        frame: OnboardingFrame(
                          camera: _camera,
                          kidAt: _kidAt,
                          showKid: _showKid,
                          showPins: _showPins,
                          showStops: _showStops,
                          routeOn: _routeOn,
                          collected: _collected,
                          bracket: _bracket,
                          flash: _flash,
                          quiz: _quiz,
                          quizCorrect: _quizCorrect,
                          count: _count,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!last)
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: TextButton(
                        onPressed: () => _enter(_scenes.length - 1),
                        child: Text(
                          onboardingSkipLabel,
                          style: AppTextStyles.label16Semibold.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 8,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg.w,
                AppSpacing.lg.h,
                AppSpacing.lg.w,
                AppSpacing.xl.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Column(
                      key: ValueKey(_index),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scene.title,
                          style:
                              (last
                                      ? AppTextStyles.display34
                                      : AppTextStyles.display24)
                                  .copyWith(
                                    color: last
                                        ? AppColors.primaryDark
                                        : AppColors.ink,
                                  ),
                        ),
                        SizedBox(height: AppSpacing.sm.h),
                        Text(
                          scene.body,
                          style: AppTextStyles.body17.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (!last)
                    Row(
                      children: [
                        for (var i = 0; i < _scenes.length - 1; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: EdgeInsets.only(right: 6.w),
                            width: i == _index ? 22.w : 8.w,
                            height: 8.w,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? AppColors.primary
                                  : AppColors.line,
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                            ),
                          ),
                      ],
                    ),
                  SizedBox(height: AppSpacing.base.h),
                  AppButton(
                    text: last ? onboardingStartLabel : onboardingNextLabel,
                    width: double.infinity,
                    textStyle: AppTextStyles.display17,
                    onPressed: last ? _finish : _next,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
