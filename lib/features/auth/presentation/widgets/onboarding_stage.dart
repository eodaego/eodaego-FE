import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/dogam_category.dart';
import '../../../../core/constants/spacing_and_radius.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/widgets/route_arrows.dart';
import '../../../course/domain/entities/course_options.dart';
import '../../../map/presentation/park_map_data.dart';

/// 공원 약도 한 장을 비추는 카메라 — 경찰과 도둑 튜토리얼과 같은 방식이다.
///
/// 장면이 바뀌어도 그림을 갈아 끼우지 않고 이 값만 움직인다. 방향(좌우 회전)은
/// 고정이라 화면이 돌지 않는다. [cx]·[cy]는 지도 한가운데에서 얼마나 비껴 보는지
/// (지도 픽셀 단위)이다.
class OnboardingCamera {
  const OnboardingCamera({
    required this.tilt,
    required this.scale,
    this.cx = 0,
    this.cy = 0,
  });

  /// 지도를 눕힌 각도(도). 0이면 위에서 내려다본다.
  final double tilt;
  final double scale;
  final double cx;
  final double cy;

  static OnboardingCamera lerp(
    OnboardingCamera a,
    OnboardingCamera b,
    double t,
  ) => OnboardingCamera(
    tilt: a.tilt + (b.tilt - a.tilt) * t,
    scale: a.scale + (b.scale - a.scale) * t,
    cx: a.cx + (b.cx - a.cx) * t,
    cy: a.cy + (b.cy - a.cy) * t,
  );
}

/// 한 프레임의 무대 상태. 장면 진행은 페이지가 맡고, 무대는 그리기만 한다.
class OnboardingFrame {
  const OnboardingFrame({
    required this.camera,
    this.kidAt = _gateMain,
    this.showKid = false,
    this.showPins = false,
    this.showStops = false,
    this.routeOn = false,
    this.collected = false,
    this.bracket = false,
    this.flash = false,
    this.quiz = false,
    this.quizCorrect = false,
    this.count = 0,
  });

  final OnboardingCamera camera;

  /// 마스코트가 서 있는 약도 위치(0~1 정규화).
  final Offset kidAt;
  final bool showKid;
  final bool showPins;

  /// 코스 번호 마커와 경로 선을 보일지.
  final bool showStops;
  final bool routeOn;

  /// 첫 번째 친구를 도감에 담았는지 — ?가 색 마커로 바뀐다.
  final bool collected;
  final bool bracket;
  final bool flash;
  final bool quiz;
  final bool quizCorrect;
  final int count;
}

/// 맹수마을(동물) — 퀴즈로 맞히는 친구.
const Offset onboardingTargetAt = Offset(0.5812, 0.5636);
const Offset _gateMain = Offset(0.0977, 0.4955);

/// 약도 가로세로 비(`map_v6.jpg`).
const _mapAspect = 1010 / 619;
const double _worldW = 900;
const double _worldH = _worldW / _mapAspect;

/// 지도 곳곳에 숨은 친구들. 앞의 하나가 퀴즈로 맞히는 친구다.
const _pins = <({Offset at, DogamCategory category})>[
  (at: onboardingTargetAt, category: DogamCategory.animal),
  (at: Offset(0.4228, 0.6122), category: DogamCategory.plant), // 식물원
  (at: Offset(0.2468, 0.4364), category: DogamCategory.place), // 음악분수
  (at: Offset(0.7573, 0.3157), category: DogamCategory.place), // 무지개분수
  (at: Offset(0.5056, 0.5459), category: DogamCategory.animal), // 꼬마동물마을
];

/// 코스 장면의 정류장. 첫 곳은 이미 담은 친구다.
const _stops = <({Offset at, DogamCategory category})>[
  (at: onboardingTargetAt, category: DogamCategory.animal), // 맹수마을
  (at: Offset(0.5452, 0.7828), category: DogamCategory.animal), // 바다동물관
  (at: Offset(0.2468, 0.4364), category: DogamCategory.place), // 음악분수
  (at: Offset(0.5056, 0.5459), category: DogamCategory.animal), // 꼬마동물마을
];

/// 카메라가 비추는 3D 지도 무대 + 그 위에 얹는 화면 요소(개수·촬영 네모·퀴즈).
class OnboardingStage extends StatelessWidget {
  const OnboardingStage({super.key, required this.frame});

  final OnboardingFrame frame;

  @override
  Widget build(BuildContext context) {
    final cam = frame.camera;
    final tilt = cam.tilt * math.pi / 180;

    // 지도를 눕히고 원근을 준다. 곱하는 순서는 확대 → 기울이기 → 이동이다.
    final world = Matrix4.identity()
      ..setEntry(3, 2, -1 / 1100)
      ..scaleByDouble(cam.scale, cam.scale, cam.scale, 1)
      ..rotateX(tilt)
      ..translateByDouble(-cam.cx, -cam.cy, 0, 1);

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.placeTint, AppColors.canvas],
                  stops: [0, .7],
                ),
              ),
              child: Align(
                alignment: const Alignment(0, .08),
                child: OverflowBox(
                  minWidth: _worldW,
                  maxWidth: _worldW,
                  minHeight: _worldH,
                  maxHeight: _worldH,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: world,
                    child: _World(frame: frame, tilt: tilt),
                  ),
                ),
              ),
            ),
          ),
          _Hud(frame: frame),
        ],
      ),
    );
  }
}

class _World extends StatelessWidget {
  const _World({required this.frame, required this.tilt});

  final OnboardingFrame frame;
  final double tilt;

  Offset _px(Offset n) => Offset(n.dx * _worldW, n.dy * _worldH);

  @override
  Widget build(BuildContext context) {
    final stopPoints = <Offset>[
      parkGateSchematicPositions[ParkGate.mainGate]!,
      for (final s in _stops) s.at,
      parkGateSchematicPositions[ParkGate.southGate]!,
    ].map(_px).toList();

    return SizedBox(
      width: _worldW,
      height: _worldH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x142B2B28),
                    blurRadius: 40,
                    offset: Offset(0, 30),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Image.asset(
                  'assets/images/course/map_v6.jpg',
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: frame.routeOn ? 1 : 0),
                duration: Duration(milliseconds: frame.routeOn ? 2200 : 200),
                curve: Curves.easeInOut,
                builder: (context, t, _) => CustomPaint(
                  painter: _RoutePainter(points: stopPoints, progress: t),
                ),
              ),
            ),
          ),
          for (var i = 0; i < _pins.length; i++)
            _actor(
              at: _pins[i].at,
              width: 70,
              height: 90,
              shadow: true,
              visible: frame.showPins && !frame.showStops,
              delay: Duration(milliseconds: 220 * i),
              child: _Pin(
                category: _pins[i].category,
                collected: i == 0 && frame.collected,
              ),
            ),
          // 코스 장면의 번호 마커
          for (var i = 0; i < _stops.length; i++)
            _actor(
              at: _stops[i].at,
              width: 56,
              height: 56,
              visible: frame.showStops,
              delay: Duration(milliseconds: 1000 + 450 * i),
              child: _NumberMarker(
                number: i + 1,
                category: _stops[i].category,
                done: i == 0,
              ),
            ),
          // 마스코트. 이동은 2.2초에 걸쳐 걸어간다.
          AnimatedPositioned(
            duration: const Duration(milliseconds: 2200),
            curve: Curves.easeInOut,
            left: frame.kidAt.dx * _worldW - 55,
            top: frame.kidAt.dy * _worldH - 110,
            width: 110,
            height: 110,
            child: _Pop(
              visible: frame.showKid,
              child: _Upright(
                tilt: tilt,
                child: Image.asset(
                  AppAssets.celebrateMascot,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 약도 위 한 점에 선 것. 지도는 눕고 이것은 기울기만큼 되돌려 세운다.
  Widget _actor({
    required Offset at,
    required double width,
    required double height,
    required bool visible,
    required Duration delay,
    required Widget child,
    bool shadow = false,
  }) {
    final p = _px(at);
    return Positioned(
      left: p.dx - width / 2,
      top: p.dy - height,
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (shadow)
            Positioned(
              left: width / 2 - 22,
              bottom: -8,
              child: _Pop(
                visible: visible,
                delay: delay,
                child: Container(
                  width: 44,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.ink.withValues(alpha: .22),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: _Upright(
              tilt: tilt,
              child: _Pop(visible: visible, delay: delay, child: child),
            ),
          ),
        ],
      ),
    );
  }
}

/// 눕힌 지도 위에서 발밑을 기준으로 세워 세운다.
class _Upright extends StatelessWidget {
  const _Upright({required this.tilt, required this.child});

  final double tilt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.identity()..rotateX(-tilt),
      child: child,
    );
  }
}

/// 나타날 때 통통 튀며 커진다. [delay]로 나오는 순서를 어긋나게 한다.
class _Pop extends StatefulWidget {
  const _Pop({required this.visible, required this.child, this.delay});

  final bool visible;
  final Duration? delay;
  final Widget child;

  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> {
  bool _shown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Pop old) {
    super.didUpdateWidget(old);
    if (old.visible != widget.visible) _sync();
  }

  void _sync() {
    _timer?.cancel();
    if (!widget.visible) {
      setState(() => _shown = false);
      return;
    }
    final delay = widget.delay ?? Duration.zero;
    if (delay == Duration.zero) {
      _shown = true;
    } else {
      _timer = Timer(delay, () {
        if (mounted) setState(() => _shown = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _shown ? 1 : 0,
      alignment: Alignment.bottomCenter,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      child: widget.child,
    );
  }
}

/// 아직 못 만난 친구(?) 또는 도감에 담은 친구.
class _Pin extends StatelessWidget {
  const _Pin({required this.category, required this.collected});

  final DogamCategory category;
  final bool collected;

  @override
  Widget build(BuildContext context) {
    final icon = switch (category) {
      DogamCategory.animal => Icons.pets_rounded,
      DogamCategory.plant => Icons.local_florist_rounded,
      DogamCategory.place => Icons.place_rounded,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: collected ? category.color : AppColors.surface,
            border: Border.all(
              color: collected ? AppColors.surface : category.color,
              width: 5,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x2E000000), blurRadius: 10),
            ],
          ),
          child: collected
              ? Icon(icon, size: 32, color: AppColors.onPrimary)
              : Text(
                  '?',
                  style: AppTextStyles.display26.copyWith(
                    color: category.color,
                  ),
                ),
        ),
        Container(
          width: 6,
          height: 22,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
          ),
        ),
      ],
    );
  }
}

class _NumberMarker extends StatelessWidget {
  const _NumberMarker({
    required this.number,
    required this.category,
    required this.done,
  });

  final int number;
  final DogamCategory category;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: category.color,
          border: Border.all(color: AppColors.surface, width: 4),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8)],
        ),
        child: done
            ? const Icon(
                Icons.check_rounded,
                size: 26,
                color: AppColors.onPrimary,
              )
            : Text(
                '$number',
                style: AppTextStyles.display19.copyWith(
                  color: AppColors.onPrimary,
                ),
              ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.points, required this.progress});

  final List<Offset> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    canvas.drawPath(
      metrics.first.extractPath(0, metrics.first.length * progress),
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    paintRouteArrows(
      canvas,
      routeArrows(points, progress: progress, spacing: 110, endMargin: 45),
      size: 18,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.progress != progress || old.points != points;
}

/// 화면에 고정된 요소 — 도감 개수, 촬영 네모, 번쩍임, 퀴즈 카드.
class _Hud extends StatelessWidget {
  const _Hud({required this.frame});

  final OnboardingFrame frame;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: AppSpacing.base.h,
          right: AppSpacing.base.w,
          child: _CountChip(count: frame.count),
        ),
        Align(
          alignment: const Alignment(0, -.12),
          child: AnimatedScale(
            scale: frame.bracket ? 1 : 1.25,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: frame.bracket ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: SizedBox(
                width: 210.w,
                height: 210.w,
                child: CustomPaint(painter: _BracketPainter()),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: frame.flash ? .9 : 0,
              duration: Duration(milliseconds: frame.flash ? 80 : 340),
              child: const ColoredBox(color: AppColors.surface),
            ),
          ),
        ),
        Positioned(
          left: 24.w,
          right: 24.w,
          bottom: 22.h,
          child: AnimatedSlide(
            offset: frame.quiz ? Offset.zero : const Offset(0, 1.4),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            child: _QuizCard(correct: frame.quizCorrect),
          ),
        ),
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: const [BoxShadow(color: Color(0x1F2B2B28), blurRadius: 12)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_rounded, size: 22.w, color: AppColors.primary),
          SizedBox(width: 6.w),
          Text(
            '$count',
            style: AppTextStyles.display16.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = DogamCategory.animal.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final arm = size.width * .16;
    for (final c in [
      (Offset.zero, 1.0, 1.0),
      (Offset(size.width, 0), -1.0, 1.0),
      (Offset(0, size.height), 1.0, -1.0),
      (Offset(size.width, size.height), -1.0, -1.0),
    ]) {
      final o = c.$1;
      canvas.drawPath(
        Path()
          ..moveTo(o.dx + arm * c.$2, o.dy)
          ..lineTo(o.dx, o.dy)
          ..lineTo(o.dx, o.dy + arm * c.$3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BracketPainter old) => false;
}

/// 앱의 퀴즈 화면을 줄인 모양 — 정답을 고르면 초록으로 바뀐다.
class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.correct});

  final bool correct;

  @override
  Widget build(BuildContext context) {
    Widget option(String text, {bool answer = false}) {
      final on = answer && correct;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 46.h,
        margin: EdgeInsets.only(top: AppSpacing.sm.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: on ? AppColors.primaryTint : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm.r),
          border: Border.all(
            color: on ? AppColors.primary : AppColors.line,
            width: 2,
          ),
        ),
        child: Text(
          text,
          style: AppTextStyles.label16Semibold.copyWith(
            color: on ? AppColors.primaryDark : AppColors.ink,
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(AppSpacing.base.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        boxShadow: const [BoxShadow(color: Color(0x2E2B2B28), blurRadius: 30)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DogamCategory.animal.label,
            style: AppTextStyles.tag13Bold.copyWith(
              color: DogamCategory.animal.dark,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            '이 친구 이름이 뭘까요?',
            style: AppTextStyles.display19.copyWith(color: AppColors.ink),
          ),
          option('너구리'),
          option('호랑이', answer: true),
          option('수달'),
        ],
      ),
    );
  }
}
