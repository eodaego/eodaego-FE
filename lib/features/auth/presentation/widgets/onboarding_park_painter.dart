import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 온보딩 무대의 공원 — 약도(`map_v6.jpg`, 1010×619)를 따라 직접 그린 입체 모형.
///
/// 좌표는 모두 약도 픽셀 기준이고, 그릴 때 무대 크기로 줄인다. 바닥은 z=0,
/// 위(카메라 쪽)가 +z다. 무대의 3D 변환 안에서 그려야 높이가 살아난다.
const mapPixelSize = Size(1010, 619);

// ============================================
// Colors (공원 색)
// ============================================
const _lawn = Color(0xFF9FD36A);
const _lawnDark = Color(0xFF7DBE52);
const _soilTop = Color(0xFF5E9A3A);
const _soilBottom = Color(0xFF7A5A3A);
const _road = Color(0xFFFBF3DC);
const _roadEdge = Color(0xFFE6D9B5);
const _water = Color(0xFF3FB6D9);
const _waterEdge = Color(0xFF2B93B8);
const _field = Color(0xFF5DBB4C);
const _track = Color(0xFFE07B4F);

// ============================================
// Shapes traced from the map (약도에서 딴 모양)
// ============================================

/// 공원 둘레.
const _outline = <Offset>[
  Offset(88, 328),
  Offset(128, 248),
  Offset(150, 172),
  Offset(205, 108),
  Offset(262, 72),
  Offset(332, 44),
  Offset(410, 22),
  Offset(520, 12),
  Offset(640, 22),
  Offset(720, 52),
  Offset(800, 72),
  Offset(905, 78),
  Offset(952, 108),
  Offset(940, 152),
  Offset(890, 205),
  Offset(842, 262),
  Offset(812, 332),
  Offset(792, 422),
  Offset(762, 502),
  Offset(722, 572),
  Offset(690, 604),
  Offset(600, 602),
  Offset(520, 578),
  Offset(420, 548),
  Offset(330, 522),
  Offset(268, 482),
  Offset(218, 440),
  Offset(198, 372),
  Offset(160, 348),
  Offset(96, 350),
];

/// 남서쪽 짙은 잔디밭(호수 둘레).
const _darkLawn = <Offset>[
  Offset(212, 318),
  Offset(262, 330),
  Offset(330, 400),
  Offset(382, 470),
  Offset(300, 486),
  Offset(250, 462),
  Offset(222, 410),
];

/// 산책로. 바깥 고리, 안쪽 고리, 정문 길, 주차장 길, 서문 길.
const _roads = <List<Offset>>[
  [
    Offset(262, 280),
    Offset(255, 200),
    Offset(300, 140),
    Offset(362, 104),
    Offset(450, 94),
    Offset(560, 96),
    Offset(610, 132),
    Offset(632, 192),
    Offset(644, 226),
    Offset(694, 252),
    Offset(722, 300),
    Offset(702, 362),
    Offset(662, 422),
    Offset(602, 470),
    Offset(482, 490),
    Offset(382, 492),
    Offset(290, 470),
    Offset(240, 420),
    Offset(215, 340),
    Offset(262, 280),
  ],
  [
    Offset(262, 285),
    Offset(330, 250),
    Offset(420, 226),
    Offset(520, 224),
    Offset(592, 240),
    Offset(622, 282),
    Offset(620, 332),
    Offset(590, 372),
    Offset(520, 386),
    Offset(460, 396),
    Offset(400, 402),
    Offset(348, 386),
    Offset(300, 332),
    Offset(262, 285),
  ],
  [Offset(644, 226), Offset(722, 196), Offset(802, 166), Offset(932, 126)],
  [Offset(570, 330), Offset(602, 420), Offset(690, 568)],
  [Offset(90, 330), Offset(262, 285)],
];

/// 호수와 연못 — 가운데, 가로 반지름, 세로 반지름.
const _lakes = <(Offset, double, double)>[
  (Offset(302, 410), 46, 28),
  (Offset(178, 286), 30, 18),
  (Offset(440, 464), 16, 8),
  (Offset(490, 462), 16, 8),
];

/// 블록 건물 — 가운데, 가로, 세로, 높이, 벽 색, 지붕 색, 둥근지.
class _Building {
  const _Building(
    this.at,
    this.w,
    this.d,
    this.h,
    this.wall,
    this.roof, {
    this.round = false,
  });

  final Offset at;
  final double w;
  final double d;
  final double h;
  final Color wall;
  final Color roof;
  final bool round;
}

const _buildings = <_Building>[
  _Building(Offset(140, 298), 52, 34, 26, Color(0xFFE8D2B0), Color(0xFF8C4A3A)),
  _Building(Offset(250, 106), 36, 24, 20, Color(0xFFF4E6D8), Color(0xFFD9534F)),
  _Building(
    Offset(226, 168),
    24,
    24,
    26,
    Color(0xFFDDE7EE),
    Color(0xFF3FA7B5),
    round: true,
  ),
  _Building(Offset(216, 220), 30, 22, 16, Color(0xFFE9E4DA), Color(0xFF6C7A89)),
  _Building(Offset(322, 310), 36, 30, 22, Color(0xFFF1E3CC), Color(0xFFB98B5E)),
  _Building(
    Offset(550, 250),
    22,
    22,
    36,
    Color(0xFFF2D8B8),
    Color(0xFF8C4A3A),
    round: true,
  ),
  _Building(
    Offset(492, 300),
    18,
    18,
    14,
    Color(0xFFE9C9A0),
    Color(0xFFC98A4B),
    round: true,
  ),
  _Building(
    Offset(512, 296),
    18,
    18,
    14,
    Color(0xFFE9C9A0),
    Color(0xFFC98A4B),
    round: true,
  ),
  _Building(Offset(546, 298), 34, 24, 18, Color(0xFFF4EBDD), Color(0xFF8E5A3C)),
  _Building(Offset(596, 330), 28, 24, 18, Color(0xFFF2C46B), Color(0xFF9A5B33)),
  _Building(Offset(548, 366), 34, 22, 16, Color(0xFFF1D6E3), Color(0xFFB0679A)),
  _Building(Offset(450, 364), 30, 24, 14, Color(0xFFDDF0EA), Color(0xFF8CCFC0)),
  _Building(
    Offset(382, 344),
    28,
    28,
    8,
    Color(0xFFE8E6E0),
    Color(0xFFCFCBC2),
    round: true,
  ),
  _Building(Offset(576, 464), 30, 22, 16, Color(0xFFE5E8EC), Color(0xFF5B7FA6)),
  _Building(Offset(506, 494), 46, 18, 12, Color(0xFFF0E2CC), Color(0xFF8C5A3C)),
  _Building(Offset(272, 460), 24, 20, 16, Color(0xFFF0E2CC), Color(0xFF6E4A3A)),
  _Building(Offset(680, 554), 30, 20, 16, Color(0xFFF0E2CC), Color(0xFF6E4A3A)),
  _Building(Offset(780, 312), 30, 20, 14, Color(0xFFEFF3F7), Color(0xFF3D73C9)),
  _Building(
    Offset(662, 150),
    12,
    12,
    64,
    Color(0xFFE26A6A),
    Color(0xFF3A3F6B),
    round: true,
  ),
  _Building(
    Offset(686, 166),
    22,
    22,
    18,
    Color(0xFFF6E3EC),
    Color(0xFFE0566F),
    round: true,
  ),
  _Building(
    Offset(650, 176),
    18,
    18,
    14,
    Color(0xFFF6E3EC),
    Color(0xFFE88BC4),
    round: true,
  ),
  _Building(Offset(822, 150), 30, 10, 26, Color(0xFFF3EDE2), Color(0xFFB5A58A)),
];

/// 바닥·물·길·건물을 그린다. 위에 서는 나무·마커는 무대가 위젯으로 얹는다.
class OnboardingParkPainter extends CustomPainter {
  OnboardingParkPainter({required this.yaw});

  /// 카메라가 돈 각도(라디안). 건물을 먼 것부터 그리는 순서에만 쓴다.
  final double yaw;

  static const _slabDepth = 22.0;
  static const _slabLayers = 11;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / mapPixelSize.width;
    canvas.save();
    canvas.scale(k, k);

    final outline = _closed(_outline);

    // Floor shadow, then the soil sides from deepest up.
    // 바닥 그림자, 그다음 흙 옆면을 가장 깊은 장부터 쌓는다.
    _atZ(canvas, -_slabDepth - 4, () {
      canvas.drawPath(
        outline.shift(const Offset(0, 18)),
        Paint()
          ..color = const Color(0x33000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    });
    for (var i = _slabLayers; i >= 1; i--) {
      final t = i / _slabLayers;
      _atZ(canvas, -_slabDepth * t, () {
        canvas.drawPath(
          outline,
          Paint()..color = Color.lerp(_soilTop, _soilBottom, t)!,
        );
      });
    }

    canvas.drawPath(outline, Paint()..color = _lawn);
    canvas.drawPath(_closed(_darkLawn), Paint()..color = _lawnDark);

    _drawField(canvas);
    for (final (c, rx, ry) in _lakes) {
      final r = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
      canvas.drawOval(r.inflate(3), Paint()..color = _waterEdge);
      canvas.drawOval(r, Paint()..color = _water);
    }

    final edge = Paint()
      ..color = _roadEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final road = Paint()
      ..color = _road
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in _roads) {
      canvas.drawPath(_open(line), edge);
    }
    for (final line in _roads) {
      canvas.drawPath(_open(line), road);
    }

    // 분수 광장
    const plaza = Offset(268, 285);
    canvas.drawCircle(plaza, 20, Paint()..color = _road);
    canvas.drawCircle(plaza, 13, Paint()..color = _water);

    // Far buildings first so nearer ones cover them.
    // 먼 건물부터 그려야 가까운 건물이 앞을 가린다.
    final c = mapPixelSize.center(Offset.zero);
    final sorted = [..._buildings]
      ..sort((a, b) => _depth(a.at - c).compareTo(_depth(b.at - c)));
    for (final b in sorted) {
      _drawBuilding(canvas, b);
    }

    canvas.restore();
  }

  /// 돌린 뒤 화면 아래쪽(카메라 쪽)일수록 큰 값.
  double _depth(Offset p) => p.dx * math.sin(yaw) + p.dy * math.cos(yaw);

  void _drawField(Canvas canvas) {
    canvas.save();
    canvas.translate(690, 420);
    canvas.rotate(-.35);
    final outer = Rect.fromCenter(center: Offset.zero, width: 92, height: 54);
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(6)),
      Paint()..color = _track,
    );
    canvas.drawRect(outer.deflate(7), Paint()..color = _field);
    canvas.drawRect(
      outer.deflate(11),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawLine(
      Offset(0, -outer.height / 2 + 11),
      Offset(0, outer.height / 2 - 11),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5,
    );
    canvas.restore();
  }

  void _drawBuilding(Canvas canvas, _Building b) {
    final rect = Rect.fromCenter(center: b.at, width: b.w, height: b.d);
    void shape(Paint p) => b.round
        ? canvas.drawOval(rect, p)
        : canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            p,
          );

    // 발밑 그림자
    shape(Paint()..color = const Color(0x26000000));
    final wallShade = Color.lerp(b.wall, Colors.black, .22)!;
    final layers = math.max(4, (b.h / 1.5).round());
    for (var i = 0; i < layers; i++) {
      final t = i / layers;
      _atZ(canvas, b.h * t, () {
        shape(Paint()..color = Color.lerp(wallShade, b.wall, t)!);
      });
    }
    _atZ(canvas, b.h, () {
      shape(Paint()..color = b.roof);
      shape(
        Paint()
          ..color = Color.lerp(b.roof, Colors.black, .25)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    });
  }

  void _atZ(Canvas canvas, double z, VoidCallback draw) {
    canvas.save();
    canvas.transform(Matrix4.translationValues(0, 0, z).storage);
    draw();
    canvas.restore();
  }

  Path _closed(List<Offset> pts) => _open(pts)..close();

  Path _open(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(OnboardingParkPainter old) => old.yaw != yaw;
}
