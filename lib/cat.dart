import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Original vector art for the talking-cat game, drawn entirely with
/// [CustomPainter] paths, ovals and gradients. No existing character was
/// copied: "Mimi" the chubby orange kitten and her tiny purple sidekick
/// "Pip" were designed for this game.
///
/// Mimi is painted in a 300 x 360 cat space, Pip in a 160 x 180 space;
/// both are scaled to fit whatever size they are given.

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

int _idx6(int v) => ((v % 6) + 6) % 6;

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint _radial(Rect rect, List<Color> colors,
    {Alignment center = const Alignment(-0.35, -0.45),
    List<double>? stops}) {
  return Paint()
    ..shader = RadialGradient(colors: colors, center: center, stops: stops)
        .createShader(rect);
}

Paint _linear(Rect rect, List<Color> colors,
    {Alignment begin = Alignment.topCenter,
    Alignment end = Alignment.bottomCenter}) {
  return Paint()
    ..shader =
        LinearGradient(colors: colors, begin: begin, end: end).createShader(rect);
}

/// A five-pointed star centred on [c] with outer radius [r].
Path _star(Offset c, double r, double rot) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final radius = i.isEven ? r : r * 0.48;
    final a = rot + i * math.pi / 5 - math.pi / 2;
    final p = Offset(c.dx + math.cos(a) * radius, c.dy + math.sin(a) * radius);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// A heart centred on [c]; [s] is roughly half its width.
Path _heart(Offset c, double s) {
  return Path()
    ..moveTo(c.dx, c.dy + s * 0.95)
    ..cubicTo(c.dx - s * 1.5, c.dy + s * 0.1, c.dx - s * 0.95, c.dy - s * 1.05,
        c.dx, c.dy - s * 0.35)
    ..cubicTo(c.dx + s * 0.95, c.dy - s * 1.05, c.dx + s * 1.5,
        c.dy + s * 0.1, c.dx, c.dy + s * 0.95)
    ..close();
}

/// A teardrop (point up) centred on [c].
Path _drop(Offset c, double s) {
  return Path()
    ..moveTo(c.dx, c.dy - s)
    ..cubicTo(c.dx + s * 0.75, c.dy - s * 0.1, c.dx + s * 0.62, c.dy + s * 0.75,
        c.dx, c.dy + s * 0.85)
    ..cubicTo(c.dx - s * 0.62, c.dy + s * 0.75, c.dx - s * 0.75,
        c.dy - s * 0.1, c.dx, c.dy - s)
    ..close();
}

/// A wavy flame tongue rising from [base], [s] tall, leaning by [lean].
Path _flame(Offset base, double s, double lean) {
  return Path()
    ..moveTo(base.dx - s * 0.42, base.dy)
    ..cubicTo(base.dx - s * 0.5, base.dy - s * 0.45, base.dx - s * 0.1 + lean,
        base.dy - s * 0.55, base.dx + lean, base.dy - s)
    ..cubicTo(base.dx + s * 0.28 + lean, base.dy - s * 0.6,
        base.dx + s * 0.5, base.dy - s * 0.4, base.dx + s * 0.42, base.dy)
    ..quadraticBezierTo(base.dx, base.dy + s * 0.16, base.dx - s * 0.42, base.dy)
    ..close();
}

// ---------------------------------------------------------------------------
// Mimi the kitten
// ---------------------------------------------------------------------------

/// Pose / expression / outfit state for Mimi. All angles are radians,
/// all 0..1 amounts are clamped while painting.
class CatPose {
  const CatPose({
    this.eyeOpen = 1,
    this.mouthOpen = 0,
    this.tailAngle = 0,
    this.bob = 0,
    this.tilt = 0,
    this.squash = 1,
    this.pawRaise = 0,
    this.leftPawRaise = 0,
    this.earTwitch = 0,
    this.sleeping = false,
    this.foam = 0,
    this.lookX = 0,
    this.lookY = 0,
    this.expression = 0,
    this.roll = 0,
    this.walkPhase = 0,
    this.shirt = 0,
    this.hat = -1,
    this.glasses = -1,
    this.bow = -1,
    this.scarf = -1,
    this.tears = 0,
    this.dizzy = 0,
    this.angry = 0,
    this.sour = 0,
    this.spicy = 0,
  });

  final double eyeOpen; // 0 closed .. 1 wide open (eyelids)
  final double mouthOpen; // 0 .. 1, drives talking / singing mouths
  final double tailAngle; // tail sway, radians
  final double bob; // vertical offset in cat-space pixels (down is +)
  final double tilt; // head/body tilt, radians
  final double squash; // vertical scale (1 = normal)
  final double pawRaise; // 0 .. 1 right paw raised
  final double leftPawRaise; // 0 .. 1 left paw raised
  final double earTwitch; // ear rotation offset, radians
  final bool sleeping;
  final double foam; // 0 .. 1 soap-bubble coverage
  final double lookX; // pupil offset -1 .. 1
  final double lookY; // pupil offset -1 .. 1
  final int expression; // see table below
  final double roll; // whole-body roll, radians (belly-tickle)
  final double walkPhase; // leg/arm swing phase; 0 = standing
  final int shirt; // 0..5 T-shirt colour/design
  final int hat; // -1 none, 0..5 cap/party/crown/flower/beanie/bandana
  final int glasses; // -1 none, 0..5 round/star/heart/cool/monocle/rainbow
  final int bow; // -1 none, 0..5 colours
  final int scarf; // -1 none, 0..5 colours
  final double tears; // 0 .. 1 tear drops
  final double dizzy; // 0 .. 1 spiral eyes + orbiting stars
  final double angry; // 0 .. 1 brow angle / red cheeks
  final double sour; // 0 .. 1 puckered sour face
  final double spicy; // 0 .. 1 red face, tongue out, flame past 0.5

  // expression: 0 normal smile, 1 laugh, 2 cry, 3 angry, 4 sleepy,
  // 5 yawn, 6 sneeze, 7 surprised, 8 sour, 9 spicy, 10 singing.
}

class CatPainter extends CustomPainter {
  CatPainter(this.pose);

  final CatPose pose;

  static const Color furLight = Color(0xFFFFC978);
  static const Color fur = Color(0xFFF6A94B);
  static const Color furDark = Color(0xFFE08A2E);
  static const Color stripe = Color(0xFFD97A26);
  static const Color cream = Color(0xFFFFF1DC);
  static const Color pink = Color(0xFFFF9FB2);
  static const Color deepPink = Color(0xFFFF7D9C);
  static const Color ink = Color(0xFF4A2C14);

  static const List<Color> _shirtBase = [
    Color(0xFFE84A4A), // 0 red
    Color(0xFF1FA8A0), // 1 teal
    Color(0xFFFFC93C), // 2 sunny yellow
    Color(0xFF8B5CF6), // 3 purple
    Color(0xFF3E8FE0), // 4 blue
    Color(0xFFFF7FA5), // 5 pink
  ];
  static const List<Color> _shirtDark = [
    Color(0xFFC23333),
    Color(0xFF14837C),
    Color(0xFFF0A81E),
    Color(0xFF6D3FD4),
    Color(0xFF2B6CB8),
    Color(0xFFE85A86),
  ];
  static const List<Color> _bowColors = [
    Color(0xFFFF6B9D),
    Color(0xFFE84A4A),
    Color(0xFF35C4D8),
    Color(0xFFFFB020),
    Color(0xFF9B6BF3),
    Color(0xFF4FD1A5),
  ];
  static const List<Color> _scarfColors = [
    Color(0xFFE84A4A),
    Color(0xFF1FA8A0),
    Color(0xFF8B5CF6),
    Color(0xFF3E8FE0),
    Color(0xFFFF9F1C),
    Color(0xFFFF6B9D),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Cat space is 300 x 360, scaled to fit and centred.
    final scale = math.min(size.width / 300, size.height / 360);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);

    // Soft ground shadow; it shrinks and fades as Mimi hops up (bob < 0).
    final hop = (-pose.bob).clamp(0.0, 70.0);
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(0, 166), width: 198 - hop * 0.95, height: 27),
      _fill(Colors.black.withValues(alpha: math.max(0.06, 0.19 - hop * 0.0016))),
    );

    canvas.translate(0, pose.bob);
    canvas.rotate(pose.tilt + pose.roll);
    canvas.scale(1, pose.squash);
    canvas.translate(-150, -180);

    final walk = math.sin(pose.walkPhase);
    canvas.translate(walk * 2.5, -walk.abs() * 2);

    final shirt = _idx6(pose.shirt);
    final shirtBase = _shirtBase[shirt];
    final shirtDark = _shirtDark[shirt];
    final angryAmt =
        math.max(_c01(pose.angry), pose.expression == 3 ? 1.0 : 0.0);

    _tail(canvas, walk);
    _feet(canvas, walk);
    _bodyAndShirt(canvas, shirt, shirtBase, shirtDark);
    _arm(canvas, -1, _c01(pose.leftPawRaise), walk, shirtBase, shirtDark);
    _arm(canvas, 1, _c01(pose.pawRaise), walk, shirtBase, shirtDark);
    _ears(canvas);
    _head(canvas, angryAmt);
    _face(canvas, angryAmt);
    if (pose.scarf >= 0) _scarf(canvas, _scarfColors[_idx6(pose.scarf)]);
    if (pose.glasses >= 0) _glasses(canvas, _idx6(pose.glasses));
    _tears(canvas);
    if (pose.dizzy > 0.02) _dizzyStars(canvas);
    if (pose.foam > 0) _foam(canvas);
    if (pose.bow >= 0) _bow(canvas, _bowColors[_idx6(pose.bow)]);
    if (pose.hat >= 0) _hat(canvas, _idx6(pose.hat));
    if (pose.sleeping) _sleepZs(canvas);
  }

  Paint _furPaint(Rect rect) => _radial(rect, const [furLight, fur, furDark],
      stops: const [0.0, 0.55, 1.0]);

  // ---- tail: fluffy, striped, cream tip, behind everything
  void _tail(Canvas canvas, double walk) {
    canvas.save();
    canvas.translate(212, 310);
    canvas.rotate(-0.12 + pose.tailAngle + walk * 0.1);
    final tail = Path()
      ..moveTo(-8, 8)
      ..cubicTo(36, 4, 60, -28, 56, -72)
      ..cubicTo(54, -102, 36, -122, 18, -112)
      ..cubicTo(0, -102, 2, -74, 10, -50)
      ..cubicTo(16, -28, 6, -10, -16, -4)
      ..close();
    canvas.drawPath(tail, _furPaint(const Rect.fromLTWH(-20, -128, 92, 144)));
    canvas.save();
    canvas.clipPath(tail);
    canvas.drawCircle(const Offset(32, -106), 21, _fill(cream));
    final band = _stroke(stripe.withValues(alpha: 0.85), 9);
    for (final y in [-34.0, -58.0, -82.0]) {
      canvas.drawArc(Rect.fromLTWH(-2, y - 15, 72, 34), 0.5, 1.9, false, band);
    }
    canvas.drawOval(const Rect.fromLTWH(16, -120, 26, 60),
        _fill(Colors.white.withValues(alpha: 0.22)));
    canvas.restore();
    canvas.drawPath(tail, _stroke(furDark.withValues(alpha: 0.4), 2.5));
    canvas.restore();
  }

  // ---- feet with toe beans; they lift alternately while walking
  void _feet(Canvas canvas, double walk) {
    for (final side in [-1.0, 1.0]) {
      final lift = math.max(0.0, side < 0 ? walk : -walk) * 13;
      final center = Offset(150 + side * 55, 337 - lift);
      final rect = Rect.fromCenter(center: center, width: 68, height: 33);
      canvas.drawOval(rect, _furPaint(rect));
      canvas.drawOval(rect, _stroke(furDark.withValues(alpha: 0.35), 2));
      for (var i = -1; i <= 1; i++) {
        canvas.drawOval(
          Rect.fromCenter(
              center: center + Offset(i * 16.0, -5), width: 11, height: 9),
          _fill(pink.withValues(alpha: 0.85)),
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: center + const Offset(0, 6), width: 20, height: 11),
        _fill(pink.withValues(alpha: 0.55)),
      );
    }
  }

  // ---- chubby pear body wearing a T-shirt
  void _bodyAndShirt(
      Canvas canvas, int shirt, Color shirtBase, Color shirtDark) {
    final body = Path()
      ..moveTo(150, 190)
      ..cubicTo(96, 190, 66, 230, 68, 278)
      ..cubicTo(70, 324, 104, 346, 150, 346)
      ..cubicTo(196, 346, 230, 324, 232, 278)
      ..cubicTo(234, 230, 204, 190, 150, 190)
      ..close();
    canvas.drawPath(body, _furPaint(const Rect.fromLTWH(62, 186, 176, 166)));
    canvas.save();
    canvas.clipPath(body);
    // Flank stripes peeking out below the shirt.
    final band = _stroke(stripe.withValues(alpha: 0.8), 8);
    for (final y in [292.0, 314.0]) {
      canvas.drawArc(Rect.fromLTWH(52, y - 16, 52, 34), 2.7, 1.0, false, band);
      canvas.drawArc(Rect.fromLTWH(196, y - 16, 52, 34), -0.55, 1.0, false, band);
    }
    // Cream belly below the hem.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(150, 318), width: 106, height: 72),
      _radial(const Rect.fromLTWH(97, 282, 106, 72),
          const [Colors.white, cream, Color(0xFFFFDFB4)]),
    );
    canvas.restore();

    // T-shirt torso with a scooped collar and a curved hem.
    final tee = Path()
      ..moveTo(88, 214)
      ..cubicTo(104, 198, 124, 216, 150, 216)
      ..cubicTo(176, 216, 196, 198, 212, 214)
      ..cubicTo(227, 242, 229, 270, 224, 295)
      ..cubicTo(188, 306, 112, 306, 76, 295)
      ..cubicTo(71, 270, 73, 242, 88, 214)
      ..close();
    canvas.drawPath(
      tee,
      _radial(const Rect.fromLTWH(70, 194, 160, 116),
          [Color.lerp(shirtBase, Colors.white, 0.38) ?? shirtBase, shirtBase, shirtDark],
          stops: const [0.0, 0.55, 1.0]),
    );
    canvas.save();
    canvas.clipPath(tee);
    _shirtDesign(canvas, shirt, shirtDark);
    // Hem band + stitching.
    canvas.drawRect(const Rect.fromLTWH(66, 288, 168, 20),
        _fill(shirtDark.withValues(alpha: 0.55)));
    final stitch = _stroke(Colors.white.withValues(alpha: 0.75), 2.2);
    for (var x = 84.0; x < 214; x += 13) {
      canvas.drawLine(Offset(x, 292), Offset(x + 7, 292), stitch);
    }
    // Soft sheen down the left side.
    canvas.drawOval(const Rect.fromLTWH(78, 206, 34, 96),
        _fill(Colors.white.withValues(alpha: 0.18)));
    canvas.restore();
    canvas.drawPath(tee, _stroke(shirtDark.withValues(alpha: 0.45), 2.5));
    // Collar ribbing.
    final collar = Path()
      ..moveTo(103, 202)
      ..cubicTo(124, 222, 176, 222, 197, 202);
    canvas.drawPath(collar, _stroke(shirtDark, 10));
    canvas.drawPath(collar, _stroke(Colors.white.withValues(alpha: 0.35), 3));
  }

  void _shirtDesign(Canvas canvas, int shirt, Color shirtDark) {
    const center = Offset(150, 256);
    switch (shirt) {
      case 0: // red: cream chest stripe + pocket
        canvas.drawRect(const Rect.fromLTWH(66, 240, 168, 17),
            _fill(cream.withValues(alpha: 0.92)));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(176, 262, 26, 24), const Radius.circular(5)),
          _fill(shirtDark.withValues(alpha: 0.8)),
        );
      case 1: // teal: polka dots
        for (var row = 0; row < 4; row++) {
          for (var col = 0; col < 5; col++) {
            canvas.drawCircle(
              Offset(92.0 + col * 29 + (row.isOdd ? 14 : 0), 226.0 + row * 21),
              6.5,
              _fill(cream.withValues(alpha: 0.85)),
            );
          }
        }
      case 2: // yellow: big orange star
        canvas.drawPath(_star(center, 30, 0.12), _fill(const Color(0xFFF07F13)));
        canvas.drawPath(
            _star(center, 30, 0.12), _stroke(Colors.white.withValues(alpha: 0.8), 3));
      case 3: // purple: pink heart
        canvas.drawPath(_heart(center, 26), _fill(const Color(0xFFFF8FB3)));
        canvas.drawCircle(center + const Offset(-10, -9), 5,
            _fill(Colors.white.withValues(alpha: 0.75)));
      case 4: // blue: sailor stripes
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(Rect.fromLTWH(66, 232.0 + i * 22, 168, 10),
              _fill(Colors.white.withValues(alpha: 0.85)));
        }
      default: // pink: white daisy
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawOval(
            Rect.fromCenter(
                center: center + Offset(math.cos(a) * 17, math.sin(a) * 17),
                width: 19,
                height: 19),
            _fill(Colors.white.withValues(alpha: 0.95)),
          );
        }
        canvas.drawCircle(center, 10, _fill(const Color(0xFFFFC93C)));
        canvas.drawOval(
          Rect.fromCenter(
              center: center + const Offset(24, 22), width: 22, height: 12),
          _fill(const Color(0xFF58B368)),
        );
    }
  }

  // ---- one arm: T-shirt sleeve, fur forearm, paw with pads.
  // side -1 = left, +1 = right; raise 0 rests on the belly, 1 waves up.
  void _arm(Canvas canvas, double side, double raise, double walk,
      Color shirtBase, Color shirtDark) {
    final rest = side * 0.52;
    final raised = -side * 2.45;
    var angle = rest + (raised - rest) * raise;
    angle += -side * walk * 0.32 * (1 - raise); // swing while walking
    canvas.save();
    canvas.translate(150 + side * 66, 224);
    canvas.rotate(angle);
    // Sleeve.
    final sleeve = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-21, -8, 42, 42), const Radius.circular(19));
    canvas.drawRRect(
        sleeve,
        _linear(const Rect.fromLTWH(-21, -8, 42, 42),
            [Color.lerp(shirtBase, Colors.white, 0.3) ?? shirtBase, shirtDark]));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-21, 24, 42, 11), const Radius.circular(5)),
      _fill(shirtDark.withValues(alpha: 0.75)),
    );
    // Forearm + paw.
    final armRect = Rect.fromLTWH(-15, 16, 30, 54);
    canvas.drawRRect(RRect.fromRectAndRadius(armRect, const Radius.circular(15)),
        _furPaint(armRect));
    canvas.drawArc(const Rect.fromLTWH(-17, 34, 34, 22), 0.4, 2.3, false,
        _stroke(stripe.withValues(alpha: 0.75), 6));
    final paw = Rect.fromCenter(center: const Offset(0, 74), width: 37, height: 33);
    canvas.drawOval(paw, _furPaint(paw));
    canvas.drawOval(paw, _stroke(furDark.withValues(alpha: 0.35), 2));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 78), width: 15, height: 12),
      _fill(deepPink.withValues(alpha: 0.9)),
    );
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(Offset(i * 11.0, 65), 4.6, _fill(pink));
    }
    canvas.restore();
  }

  // ---- ears (behind the head), twitching around their base
  void _ears(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(150 + side * 70, 72);
      canvas.rotate(side * (0.2 + pose.earTwitch));
      final ear = Path()
        ..moveTo(-37, 36)
        ..cubicTo(-42, -8, -24, -46, 0, -60)
        ..cubicTo(26, -44, 40, -6, 35, 38)
        ..cubicTo(16, 25, -18, 25, -37, 36)
        ..close();
      canvas.drawPath(ear, _furPaint(const Rect.fromLTWH(-44, -64, 88, 106)));
      canvas.drawPath(ear, _stroke(furDark.withValues(alpha: 0.4), 2.5));
      final inner = Path()
        ..moveTo(-20, 24)
        ..cubicTo(-23, -8, -13, -32, 1, -42)
        ..cubicTo(16, -30, 22, -4, 19, 26)
        ..cubicTo(7, 17, -9, 17, -20, 24)
        ..close();
      canvas.drawPath(
        inner,
        _radial(const Rect.fromLTWH(-24, -44, 48, 74),
            const [Color(0xFFFFC2CF), pink, deepPink]),
      );
      // Fluffy inner-ear tuft.
      final tuft = Path()
        ..moveTo(-12, 22)
        ..lineTo(-4, 2)
        ..lineTo(1, 18)
        ..lineTo(7, 0)
        ..lineTo(12, 22)
        ..close();
      canvas.drawPath(tuft, _fill(cream.withValues(alpha: 0.9)));
      canvas.drawArc(const Rect.fromLTWH(-26, -58, 52, 30), 3.5, 2.3, false,
          _stroke(stripe.withValues(alpha: 0.8), 6));
      canvas.restore();
    }
  }

  // ---- big glossy head with cheek tufts, stripes and muzzle
  void _head(Canvas canvas, double angryAmt) {
    final headRect =
        Rect.fromCenter(center: const Offset(150, 124), width: 214, height: 184);
    canvas.drawOval(headRect, _furPaint(headRect));
    canvas.save();
    canvas.clipPath(Path()..addOval(headRect));
    // Spicy flush washes over the whole face.
    final spicyAmt = math.max(_c01(pose.spicy),
        pose.expression == 9 ? 0.65 : 0.0);
    if (spicyAmt > 0) {
      canvas.drawRect(headRect,
          _fill(const Color(0xFFFF3B30).withValues(alpha: spicyAmt * 0.2)));
    }
    // Forehead stripes.
    for (final dx in [-30.0, 0.0, 30.0]) {
      canvas.save();
      canvas.translate(150 + dx, 52);
      canvas.rotate(dx * 0.006);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5, -14, 10, 30), const Radius.circular(5)),
        _fill(stripe.withValues(alpha: 0.85)),
      );
      canvas.restore();
    }
    // Cheek stripes.
    final band = _stroke(stripe.withValues(alpha: 0.75), 7);
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        canvas.drawArc(
          Rect.fromLTWH(side < 0 ? 30 : 218, 118.0 + i * 24, 52, 30),
          side < 0 ? 2.9 : -0.85,
          0.95,
          false,
          band,
        );
      }
    }
    // Glossy highlight.
    canvas.drawOval(const Rect.fromLTWH(66, 44, 92, 52),
        _fill(Colors.white.withValues(alpha: 0.28)));
    canvas.restore();
    canvas.drawOval(headRect, _stroke(furDark.withValues(alpha: 0.35), 2.5));

    // Cheek fur tufts sticking out at the sides.
    for (final side in [-1.0, 1.0]) {
      final tuft = Path()
        ..moveTo(150 + side * 94, 128)
        ..lineTo(150 + side * 122, 140)
        ..lineTo(150 + side * 96, 150)
        ..lineTo(150 + side * 120, 164)
        ..lineTo(150 + side * 92, 172)
        ..close();
      canvas.drawPath(tuft, _fill(fur));
    }

    // Two-lobed cream muzzle + chin.
    for (final dx in [-27.0, 27.0]) {
      final lobe =
          Rect.fromCenter(center: Offset(150 + dx, 164), width: 62, height: 48);
      canvas.drawOval(
          lobe,
          _radial(lobe,
              const [Colors.white, cream, Color(0xFFFFDFB4)]));
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(150, 186), width: 56, height: 30),
      _fill(cream),
    );

    // Blush, redder and stronger when angry or spicy.
    final blush = Color.lerp(pink, const Color(0xFFFF4040),
            math.max(angryAmt, _c01(pose.spicy))) ??
        pink;
    for (final dx in [-74.0, 74.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(150 + dx, 158), width: 40, height: 25),
        _fill(blush.withValues(alpha: 0.42 + angryAmt * 0.38)),
      );
    }
  }

  // ---- eyes, brows, nose, mouth, whiskers
  void _face(Canvas canvas, double angryAmt) {
    _eye(canvas, const Offset(106, 118));
    _eye(canvas, const Offset(194, 118));
    _brows(canvas, angryAmt);
    _whiskers(canvas);

    // Pink heart-ish nose with a shine.
    final nose = Path()
      ..moveTo(137, 147)
      ..quadraticBezierTo(150, 139, 163, 147)
      ..quadraticBezierTo(160, 160, 150, 161)
      ..quadraticBezierTo(140, 160, 137, 147)
      ..close();
    canvas.drawPath(
        nose,
        _radial(const Rect.fromLTWH(136, 138, 28, 25),
            const [Color(0xFFFFB3C2), deepPink, Color(0xFFF0567E)]));
    canvas.drawCircle(const Offset(144, 146), 3.2,
        _fill(Colors.white.withValues(alpha: 0.85)));
    if (pose.expression == 6) {
      // Sneeze scrunch lines over the nose bridge.
      final scrunch = _stroke(ink.withValues(alpha: 0.65), 3.5);
      canvas.drawLine(const Offset(138, 134), const Offset(146, 140), scrunch);
      canvas.drawLine(const Offset(162, 134), const Offset(154, 140), scrunch);
    }

    _mouth(canvas);
  }

  void _eye(Canvas canvas, Offset center) {
    final expr = pose.expression;
    var open = pose.sleeping ? 0.0 : _c01(pose.eyeOpen);
    if (expr == 4) open = math.min(open, 0.38); // sleepy half-lids
    if (expr == 6) open = 0; // sneeze squeeze
    final rect = Rect.fromCenter(center: center, width: 47, height: 57);

    if (expr == 6) {
      // Scrunched >< eyes.
      final p = _stroke(ink, 5.5);
      final dir = center.dx < 150 ? 1.0 : -1.0;
      canvas.drawLine(center + Offset(-13 * dir, -9),
          center + Offset(11 * dir, 1), p);
      canvas.drawLine(center + Offset(11 * dir, 1),
          center + Offset(-13 * dir, 11), p);
      return;
    }
    if (open < 0.13 || expr == 1) {
      // Closed eye: happy upward arc when laughing/blinking, gentle
      // downward arc when sleeping or sleepy.
      final happy = expr == 1 || (!pose.sleeping && expr != 4);
      canvas.drawArc(
        Rect.fromCenter(center: center, width: 38, height: 30),
        happy ? math.pi + 0.35 : 0.3,
        math.pi - 0.65,
        false,
        _stroke(ink, 5.5),
      );
      // Little lash flick.
      final dir = center.dx < 150 ? -1.0 : 1.0;
      canvas.drawLine(center + Offset(dir * 17, happy ? 3 : 8),
          center + Offset(dir * 23, happy ? -3 : 12), _stroke(ink, 4));
      return;
    }

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawOval(
        rect,
        _radial(rect, const [Colors.white, Color(0xFFEAF6FF)],
            center: const Alignment(0, -0.6)));
    // Big blue iris, pupil offset by the look direction.
    final look = Offset(
      pose.lookX.clamp(-1.0, 1.0) * 7.5,
      pose.lookY.clamp(-1.0, 1.0) * 5.5,
    );
    final irisCenter = center + look;
    final irisRect =
        Rect.fromCenter(center: irisCenter, width: 35, height: 41);
    canvas.drawOval(
      irisRect,
      _radial(
        irisRect,
        const [Color(0xFFA8DEFF), Color(0xFF2E9BE8), Color(0xFF14589E)],
        center: const Alignment(-0.25, -0.45),
        stops: const [0.0, 0.55, 1.0],
      ),
    );
    canvas.drawOval(
      Rect.fromCenter(center: irisCenter, width: 17, height: 23),
      _fill(const Color(0xFF101E33)),
    );
    canvas.drawCircle(irisCenter + const Offset(-5, -8), 5,
        _fill(Colors.white));
    canvas.drawCircle(irisCenter + const Offset(5, 6), 2.6,
        _fill(Colors.white.withValues(alpha: 0.9)));
    // Watery extra shine when crying.
    if (expr == 2) {
      canvas.drawOval(
        Rect.fromCenter(
            center: center + const Offset(0, 20), width: 34, height: 13),
        _fill(const Color(0xFF9AD6FF).withValues(alpha: 0.75)),
      );
    }
    // Eyelid sliding down from the top.
    if (open < 0.98) {
      final lidBottom = rect.top + (1 - open) * rect.height;
      final lid = Path()
        ..moveTo(rect.left - 2, rect.top - 2)
        ..lineTo(rect.right + 2, rect.top - 2)
        ..lineTo(rect.right + 2, lidBottom)
        ..quadraticBezierTo(center.dx, lidBottom + 9, rect.left - 2, lidBottom)
        ..close();
      canvas.drawPath(lid, _fill(fur));
      final edge = Path()
        ..moveTo(rect.left + 1, lidBottom)
        ..quadraticBezierTo(center.dx, lidBottom + 9, rect.right - 1, lidBottom);
      canvas.drawPath(edge, _stroke(ink, 4.5));
    }
    // Dizzy spiral fades in over the eye.
    if (pose.dizzy > 0.02) {
      canvas.drawRect(
          rect, _fill(Colors.white.withValues(alpha: _c01(pose.dizzy) * 0.65)));
      final spiral = Path();
      for (var i = 0; i <= 44; i++) {
        final t = i / 44;
        final a = t * math.pi * 5.2;
        final r = 2 + t * 15;
        final p = Offset(
            center.dx + math.cos(a) * r, center.dy + math.sin(a) * r * 1.15);
        if (i == 0) {
          spiral.moveTo(p.dx, p.dy);
        } else {
          spiral.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
          spiral,
          _stroke(const Color(0xFF5B3A8E).withValues(alpha: _c01(pose.dizzy)),
              3.6));
    }
    canvas.restore();
    // Upper lash line.
    canvas.drawArc(rect, math.pi * 1.04, math.pi * 0.92, false,
        _stroke(ink, 5));
  }

  void _brows(Canvas canvas, double angryAmt) {
    final expr = pose.expression;
    final p = _stroke(const Color(0xFF8A4B1F), 6);
    for (final side in [-1.0, 1.0]) {
      var innerY = 82.0;
      var outerY = 78.0;
      if (angryAmt > 0) {
        innerY += 13 * angryAmt;
        outerY -= 5 * angryAmt;
      }
      if (expr == 2) {
        innerY -= 9; // sad / pleading
        outerY += 5;
      }
      if (expr == 7) {
        innerY -= 9; // surprised, raised
        outerY -= 9;
      }
      if (expr == 4 || pose.sleeping) {
        innerY += 5;
        outerY += 5;
      }
      if (expr == 8) {
        innerY += 4; // sour wince
        outerY -= 3;
      }
      final inner = Offset(150 + side * 24, innerY);
      final outer = Offset(150 + side * 66, outerY);
      final brow = Path()
        ..moveTo(outer.dx, outer.dy)
        ..quadraticBezierTo(150 + side * 45, math.min(innerY, outerY) - 7,
            inner.dx, inner.dy);
      canvas.drawPath(brow, p);
    }
  }

  void _whiskers(Canvas canvas) {
    final droop = pose.expression == 4 || pose.sleeping ? 7.0 : 0.0;
    final p = _stroke(Colors.white.withValues(alpha: 0.9), 3.2);
    final shadow = _stroke(furDark.withValues(alpha: 0.35), 3.2);
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final start = Offset(150 + side * 46, 154.0 + i * 10);
        final end = Offset(150 + side * 112, 142.0 + i * 13 + droop);
        final mid = Offset(150 + side * 82, (start.dy + end.dy) / 2 - 3);
        final line = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
        canvas.drawPath(line.shift(const Offset(0, 1.6)), shadow);
        canvas.drawPath(line, p);
      }
    }
  }

  // ---- mouth: expression first, sour/spicy modulate a neutral face
  void _mouth(Canvas canvas) {
    final expr = pose.expression;
    final open = _c01(pose.mouthOpen);
    if (expr == 0 && pose.sour > 0.25) {
      _pucker(canvas, _c01(pose.sour));
      return;
    }
    if (expr == 0 && pose.spicy > 0.25) {
      _spicyMouth(canvas, _c01(pose.spicy));
      return;
    }
    switch (expr) {
      case 1: // laugh: wide open D with teeth and tongue
        final mouth = Path()
          ..moveTo(121, 163)
          ..quadraticBezierTo(150, 156, 179, 163)
          ..quadraticBezierTo(177, 198, 150, 202)
          ..quadraticBezierTo(123, 198, 121, 163)
          ..close();
        _openMouth(canvas, mouth, const Rect.fromLTWH(119, 154, 62, 50));
      case 2: // cry: wobbly frown
        canvas.drawArc(const Rect.fromLTWH(131, 170, 38, 28), math.pi + 0.35,
            math.pi - 0.7, false, _stroke(ink, 5));
      case 3: // angry: frown with gritted zigzag teeth
        final teeth = Path()..moveTo(130, 182);
        for (var i = 0; i < 5; i++) {
          teeth.lineTo(134.0 + i * 8, 174);
          teeth.lineTo(138.0 + i * 8, 182);
        }
        canvas.drawPath(teeth, _stroke(ink, 4.5));
      case 4: // sleepy: tiny flat mouth
        canvas.drawArc(const Rect.fromLTWH(140, 164, 20, 14), 0.35,
            math.pi - 0.7, false, _stroke(ink, 4.5));
      case 5: // yawn: big oval
        final mouth = Path()
          ..addOval(Rect.fromCenter(
              center: const Offset(150, 184), width: 42, height: 54));
        _openMouth(canvas, mouth, const Rect.fromLTWH(128, 156, 44, 56));
      case 6: // sneeze: small open mouth + motion lines
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 176), width: 26, height: 19),
          _fill(const Color(0xFF8E2F3C)),
        );
        final lines = _stroke(const Color(0xFF7FB6D9), 4);
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(Offset(150 + side * 62, 168),
              Offset(150 + side * 84, 160), lines);
          canvas.drawLine(Offset(150 + side * 64, 186),
              Offset(150 + side * 88, 190), lines);
        }
      case 7: // surprised O
        canvas.drawCircle(const Offset(150, 178), 12,
            _fill(const Color(0xFF8E2F3C)));
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 184), width: 14, height: 9),
          _fill(const Color(0xFFFF8FA3)),
        );
      case 8: // sour pucker
        _pucker(canvas, math.max(0.75, _c01(pose.sour)));
      case 9: // spicy: tongue out, flame
        _spicyMouth(canvas, math.max(0.8, _c01(pose.spicy)));
      case 10: // singing: open oval that follows mouthOpen + notes
        final h = 20 + open * 30;
        final mouth = Path()
          ..addOval(Rect.fromCenter(
              center: Offset(150, 166 + h / 2), width: 36, height: h));
        _openMouth(canvas, mouth, Rect.fromLTWH(131, 164, 38, h + 4));
        _musicNote(canvas, const Offset(238, 104), 1, const Color(0xFF8B5CF6));
        _musicNote(canvas, const Offset(60, 88), 0.72,
            const Color(0xFFFF6B9D).withValues(alpha: 0.8));
      default: // 0 normal: smile, or talking open mouth
        if (open > 0.08) {
          final h = 12 + open * 34;
          final mouth = Path()
            ..addOval(Rect.fromCenter(
                center: Offset(150, 166 + h / 2), width: 38, height: h));
          _openMouth(canvas, mouth, Rect.fromLTWH(130, 164, 40, h + 4));
        } else {
          final smile = _stroke(ink, 4.5);
          canvas.drawArc(const Rect.fromLTWH(127, 158, 23, 19), 0.25, 2.15,
              false, smile);
          canvas.drawArc(const Rect.fromLTWH(150, 158, 23, 19), 0.75, 2.15,
              false, smile);
        }
    }
  }

  /// Fills an open-mouth [path]: dark interior, white teeth, pink tongue.
  void _openMouth(Canvas canvas, Path path, Rect bounds) {
    canvas.drawPath(
      path,
      _radial(bounds, const [Color(0xFFB0404F), Color(0xFF7E2434)],
          center: const Alignment(0, -0.5)),
    );
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTWH(bounds.left, bounds.top, bounds.width, bounds.height * 0.3),
      _fill(Colors.white),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(bounds.center.dx, bounds.bottom - bounds.height * 0.16),
          width: bounds.width * 0.62,
          height: bounds.height * 0.42),
      _radial(
          Rect.fromLTWH(bounds.left, bounds.bottom - bounds.height * 0.4,
              bounds.width, bounds.height * 0.45),
          const [Color(0xFFFFB3C2), Color(0xFFFF8FA3)]),
    );
    canvas.restore();
    canvas.drawPath(path, _stroke(ink.withValues(alpha: 0.55), 3));
  }

  void _pucker(Canvas canvas, double amount) {
    final w = 13 + amount * 7;
    final lips = _stroke(const Color(0xFFC24A63), 5);
    canvas.drawArc(Rect.fromCenter(center: Offset(150 - w / 2, 170), width: w, height: 15),
        math.pi + 0.3, math.pi - 0.6, false, lips);
    canvas.drawArc(Rect.fromCenter(center: Offset(150 + w / 2, 170), width: w, height: 15),
        math.pi + 0.3, math.pi - 0.6, false, lips);
    canvas.drawArc(Rect.fromCenter(center: const Offset(150, 176), width: w * 1.5, height: 13),
        0.35, math.pi - 0.7, false, lips);
    canvas.drawCircle(const Offset(150, 172), 3, _fill(const Color(0xFF8E2F3C)));
    // Sucked-in cheek lines.
    final cheek = _stroke(furDark.withValues(alpha: 0.6), 3.5);
    for (final side in [-1.0, 1.0]) {
      canvas.drawArc(
        Rect.fromLTWH(side < 0 ? 84 : 186, 162, 30, 26),
        side < 0 ? -0.7 : math.pi - 1.9,
        1.5,
        false,
        cheek,
      );
    }
  }

  void _spicyMouth(Canvas canvas, double amount) {
    final mouth = Path()
      ..moveTo(128, 166)
      ..quadraticBezierTo(150, 160, 172, 166)
      ..quadraticBezierTo(170, 188, 150, 190)
      ..quadraticBezierTo(130, 188, 128, 166)
      ..close();
    _openMouth(canvas, mouth, const Rect.fromLTWH(126, 158, 48, 34));
    // Long tongue lolling out.
    canvas.save();
    canvas.translate(150, 184);
    canvas.rotate(0.16);
    final tongue = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10, 0, 20, 34), const Radius.circular(10));
    canvas.drawRRect(
        tongue,
        _linear(const Rect.fromLTWH(-10, 0, 20, 34),
            const [Color(0xFFFF8FA3), Color(0xFFF0567E)]));
    canvas.drawLine(const Offset(0, 6), const Offset(0, 27),
        _stroke(const Color(0xFFD6456B), 3));
    canvas.restore();
    if (amount > 0.5) {
      final s = 26 + amount * 22;
      canvas.drawPath(_flame(const Offset(186, 184), s, 7),
          _fill(const Color(0xFFF97316).withValues(alpha: 0.92)));
      canvas.drawPath(_flame(const Offset(186, 184), s * 0.62, 5),
          _fill(const Color(0xFFFBBF24)));
      canvas.drawPath(_flame(const Offset(186, 184), s * 0.34, 3),
          _fill(const Color(0xFFFFF3C4)));
    }
  }

  void _musicNote(Canvas canvas, Offset at, double scale, Color color) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale, scale);
    canvas.rotate(-0.18);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 14), width: 17, height: 12),
      _fill(color),
    );
    canvas.drawRect(const Rect.fromLTWH(6, -18, 4, 32), _fill(color));
    final flag = Path()
      ..moveTo(10, -18)
      ..quadraticBezierTo(24, -13, 21, 0)
      ..quadraticBezierTo(17, -8, 10, -9)
      ..close();
    canvas.drawPath(flag, _fill(color));
    canvas.restore();
  }

  // ---- tear drops streaming from both eyes
  void _tears(Canvas canvas) {
    final amount = math.max(
        _c01(pose.tears), pose.expression == 2 ? 0.85 : 0.0);
    if (amount <= 0.02) return;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final t = (amount * 1.4 - i * 0.34).clamp(0.0, 1.0);
        if (t <= 0) continue;
        final at = Offset(150 + side * (52 + i * 7), 146.0 + i * 34);
        canvas.drawPath(
          _drop(at, 6 + t * 7),
          _fill(const Color(0xFF5FB8F5).withValues(alpha: 0.35 + t * 0.55)),
        );
        canvas.drawCircle(at + const Offset(-2.5, 2), 2,
            _fill(Colors.white.withValues(alpha: 0.85)));
      }
    }
  }

  // ---- gold stars orbiting the head while dizzy
  void _dizzyStars(Canvas canvas) {
    final amount = _c01(pose.dizzy);
    for (var i = 0; i < 3; i++) {
      final a = amount * math.pi * 2 + i * math.pi * 2 / 3;
      final at = Offset(150 + math.cos(a) * 92, 56 + math.sin(a) * 27);
      final star = _star(at, 12, a);
      canvas.drawPath(
          star, _fill(const Color(0xFFFFC93C).withValues(alpha: amount)));
      canvas.drawPath(
          star,
          _stroke(
              const Color(0xFFF07F13).withValues(alpha: amount), 2.2));
    }
  }

  // ---- soap foam bubbles for bath time
  void _foam(Canvas canvas) {
    const bubbles = <Offset>[
      Offset(104, 58), Offset(140, 40), Offset(178, 44), Offset(208, 70),
      Offset(74, 104), Offset(230, 112), Offset(120, 66), Offset(168, 62),
      Offset(96, 214), Offset(206, 218), Offset(150, 232), Offset(84, 276),
      Offset(218, 280), Offset(150, 312), Offset(112, 330), Offset(192, 332),
    ];
    final count = (bubbles.length * _c01(pose.foam)).round();
    for (var i = 0; i < count; i++) {
      final r = 13.0 + (i % 4) * 3.5;
      final rect = Rect.fromCircle(center: bubbles[i], radius: r);
      canvas.drawCircle(
        bubbles[i],
        r,
        _radial(rect, const [Colors.white, Color(0xFFDFF3FF)],
            center: const Alignment(-0.4, -0.45)),
      );
      canvas.drawCircle(bubbles[i], r,
          _stroke(const Color(0xFFB9E2F7).withValues(alpha: 0.8), 1.8));
      canvas.drawCircle(bubbles[i] + Offset(-r * 0.35, -r * 0.4), r * 0.26,
          _fill(Colors.white.withValues(alpha: 0.95)));
    }
  }

  // ---- floating Zzz while sleeping
  void _sleepZs(Canvas canvas) {
    const spots = [Offset(228, 84), Offset(248, 58), Offset(272, 28)];
    for (var i = 0; i < spots.length; i++) {
      final s = 11.0 + i * 6;
      final at = spots[i];
      final z = Path()
        ..moveTo(at.dx - s / 2, at.dy - s / 2)
        ..lineTo(at.dx + s / 2, at.dy - s / 2)
        ..lineTo(at.dx - s / 2, at.dy + s / 2)
        ..lineTo(at.dx + s / 2, at.dy + s / 2);
      canvas.drawPath(
          z,
          _stroke(const Color(0xFF7C9CD6).withValues(alpha: 0.55 + i * 0.18),
              4));
    }
  }

  // ---- outfit: striped scarf with a hanging tail and fringe
  void _scarf(Canvas canvas, Color color) {
    final dark = Color.lerp(color, Colors.black, 0.22) ?? color;
    // Hanging tail over the shirt.
    canvas.save();
    canvas.translate(196, 214);
    canvas.rotate(0.07);
    final tail = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-16, 0, 32, 64), const Radius.circular(9));
    canvas.drawRRect(
        tail,
        _linear(const Rect.fromLTWH(-16, 0, 32, 64),
            [Color.lerp(color, Colors.white, 0.25) ?? color, dark]));
    for (final y in [16.0, 34.0]) {
      canvas.drawRect(Rect.fromLTWH(-16, y, 32, 8),
          _fill(Colors.white.withValues(alpha: 0.4)));
    }
    final fringe = _stroke(dark, 3.4);
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
          Offset(i * 6.5, 62), Offset(i * 6.5, 74), fringe);
    }
    canvas.restore();
    // Neck band.
    final band = RRect.fromRectAndRadius(
        const Rect.fromLTWH(90, 192, 120, 31), const Radius.circular(15));
    canvas.drawRRect(
        band,
        _linear(const Rect.fromLTWH(90, 192, 120, 31),
            [Color.lerp(color, Colors.white, 0.3) ?? color, dark]));
    canvas.save();
    canvas.clipRRect(band);
    for (var x = 104.0; x < 206; x += 24) {
      canvas.drawRect(Rect.fromLTWH(x, 190, 10, 35),
          _fill(Colors.white.withValues(alpha: 0.35)));
    }
    canvas.restore();
    canvas.drawCircle(const Offset(198, 208), 13, _fill(dark));
    canvas.drawCircle(const Offset(194, 203), 4,
        _fill(Colors.white.withValues(alpha: 0.5)));
  }

  // ---- outfit: glasses, six styles
  void _glasses(Canvas canvas, int kind) {
    const left = Offset(106, 118);
    const right = Offset(194, 118);
    void temples(Paint p) {
      canvas.drawLine(const Offset(80, 110), const Offset(52, 100), p);
      canvas.drawLine(const Offset(220, 110), const Offset(248, 100), p);
    }

    switch (kind) {
      case 0: // classic round
        final p = _stroke(const Color(0xFF333333), 6);
        canvas.drawCircle(left, 30, p);
        canvas.drawCircle(right, 30, p);
        canvas.drawLine(const Offset(136, 112), const Offset(164, 112), p);
        temples(p);
      case 1: // gold stars
        final p = _stroke(const Color(0xFFF0A81E), 5.5);
        for (final c in [left, right]) {
          final star = _star(c, 37, 0);
          canvas.drawPath(
              star, _fill(const Color(0xFFFFE9A8).withValues(alpha: 0.3)));
          canvas.drawPath(star, p);
        }
        canvas.drawLine(const Offset(140, 112), const Offset(160, 112), p);
        temples(p);
      case 2: // pink hearts
        final p = _stroke(const Color(0xFFFF5E8A), 5.5);
        for (final c in [left, right]) {
          final heart = _heart(c + const Offset(0, 2), 31);
          canvas.drawPath(
              heart, _fill(const Color(0xFFFFC2D4).withValues(alpha: 0.35)));
          canvas.drawPath(heart, p);
        }
        canvas.drawLine(const Offset(140, 108), const Offset(160, 108), p);
        temples(p);
      case 3: // cool shades
        for (final c in [left, right]) {
          final lens = Path()
            ..moveTo(c.dx - 32, c.dy - 16)
            ..lineTo(c.dx + 32, c.dy - 16)
            ..quadraticBezierTo(c.dx + 30, c.dy + 24, c.dx, c.dy + 27)
            ..quadraticBezierTo(c.dx - 30, c.dy + 24, c.dx - 32, c.dy - 16)
            ..close();
          canvas.drawPath(
              lens,
              _linear(Rect.fromCenter(center: c, width: 64, height: 46),
                  const [Color(0xFF3A4A63), Color(0xFF10151F)]));
          canvas.save();
          canvas.clipPath(lens);
          final shine = Path()
            ..moveTo(c.dx - 18, c.dy + 26)
            ..lineTo(c.dx + 6, c.dy - 18)
            ..lineTo(c.dx + 18, c.dy - 18)
            ..lineTo(c.dx - 6, c.dy + 26)
            ..close();
          canvas.drawPath(
              shine, _fill(Colors.white.withValues(alpha: 0.32)));
          canvas.restore();
          canvas.drawPath(lens, _stroke(Colors.black, 4));
        }
        canvas.drawLine(const Offset(138, 106), const Offset(162, 106),
            _stroke(Colors.black, 7));
        temples(_stroke(Colors.black, 6));
      case 4: // gold monocle with a dotted chain
        final p = _stroke(const Color(0xFFD9A441), 5.5);
        canvas.drawCircle(right, 31, p);
        canvas.drawCircle(right, 31,
            _fill(const Color(0xFFDFF3FF).withValues(alpha: 0.22)));
        for (var i = 0; i <= 7; i++) {
          final t = i / 7;
          final at = Offset(
            222 + math.sin(t * math.pi) * 14,
            140 + t * 66,
          );
          canvas.drawCircle(at, 2.8, _fill(const Color(0xFFD9A441)));
        }
        canvas.drawPath(_star(const Offset(224, 214), 8, 0.4),
            _fill(const Color(0xFFFFC93C)));
      default: // rainbow rings
        const rings = [
          Color(0xFFE84A4A),
          Color(0xFFFFB020),
          Color(0xFF3E8FE0),
        ];
        for (final c in [left, right]) {
          for (var i = 0; i < rings.length; i++) {
            canvas.drawCircle(c, 31.0 - i * 5, _stroke(rings[i], 4.6));
          }
        }
        canvas.drawLine(const Offset(136, 112), const Offset(164, 112),
            _stroke(const Color(0xFF8B5CF6), 6));
        temples(_stroke(const Color(0xFF8B5CF6), 5.5));
    }
  }

  // ---- outfit: hair bow on the right ear, six colours
  void _bow(Canvas canvas, Color color) {
    final dark = Color.lerp(color, Colors.black, 0.2) ?? color;
    canvas.save();
    canvas.translate(224, 46);
    canvas.rotate(0.32);
    for (final side in [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(0, 0)
        ..cubicTo(side * 16, -20, side * 40, -18, side * 42, -2)
        ..cubicTo(side * 40, 14, side * 15, 17, 0, 4)
        ..close();
      canvas.drawPath(
          loop,
          _radial(Rect.fromLTWH(side < 0 ? -44 : 0, -22, 44, 42),
              [Color.lerp(color, Colors.white, 0.35) ?? color, color, dark],
              stops: const [0.0, 0.6, 1.0]));
      canvas.drawPath(loop, _stroke(dark.withValues(alpha: 0.55), 2.4));
      canvas.drawCircle(Offset(side * 26, -6), 4,
          _fill(Colors.white.withValues(alpha: 0.75)));
      canvas.drawCircle(Offset(side * 16, 6), 3,
          _fill(Colors.white.withValues(alpha: 0.6)));
      // Ribbon tail.
      final tail = Path()
        ..moveTo(side * 4, 8)
        ..lineTo(side * 18, 30)
        ..lineTo(side * 8, 28)
        ..lineTo(side * 2, 36)
        ..lineTo(side * -2, 12)
        ..close();
      canvas.drawPath(tail, _fill(dark));
    }
    canvas.drawCircle(Offset.zero, 10, _fill(dark));
    canvas.drawCircle(const Offset(-3, -3), 3.5,
        _fill(Colors.white.withValues(alpha: 0.7)));
    canvas.restore();
  }

  // ---- outfit: hats, six styles
  void _hat(Canvas canvas, int kind) {
    switch (kind) {
      case 0: // teal baseball cap
        const dome = Rect.fromLTWH(94, 4, 112, 92);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFF4FD1C5), Color(0xFF159E93)]));
        final seams = _stroke(const Color(0xFF0F7A72).withValues(alpha: 0.7), 3);
        canvas.drawArc(const Rect.fromLTWH(118, 6, 64, 88), math.pi, math.pi,
            false, seams);
        canvas.drawCircle(const Offset(150, 8), 7,
            _fill(const Color(0xFFFFC93C)));
        final brim = Rect.fromCenter(
            center: const Offset(196, 52), width: 88, height: 21);
        canvas.drawOval(
            brim,
            _linear(brim, const [Color(0xFF1FB3A6), Color(0xFF0F7A72)]));
        canvas.drawPath(_star(const Offset(150, 36), 11, 0),
            _fill(Colors.white.withValues(alpha: 0.9)));
      case 1: // striped party cone with pompom
        final cone = Path()
          ..moveTo(112, 64)
          ..lineTo(150, -26)
          ..lineTo(188, 64)
          ..close();
        canvas.drawPath(
            cone,
            _linear(const Rect.fromLTWH(110, -28, 80, 94),
                const [Color(0xFFB388FF), Color(0xFF7C4DFF)]));
        canvas.save();
        canvas.clipPath(cone);
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(Rect.fromLTWH(104, 6.0 + i * 24, 92, 11),
              _fill(const Color(0xFFFF8FB3).withValues(alpha: 0.85)));
        }
        canvas.restore();
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 65), width: 84, height: 17),
          _fill(const Color(0xFFFF6B9D)),
        );
        canvas.drawCircle(const Offset(150, -30), 13,
            _radial(const Rect.fromLTWH(136, -44, 28, 28),
                const [Color(0xFFFFE082), Color(0xFFFFB020)]));
      case 2: // gold crown with gems
        final crown = Path()
          ..moveTo(102, 68)
          ..lineTo(100, 20)
          ..lineTo(126, 42)
          ..lineTo(150, 10)
          ..lineTo(174, 42)
          ..lineTo(200, 20)
          ..lineTo(198, 68)
          ..close();
        canvas.drawPath(
            crown,
            _linear(const Rect.fromLTWH(98, 8, 104, 62),
                const [Color(0xFFFFE082), Color(0xFFF5B921), Color(0xFFD9940D)]));
        canvas.drawPath(
            crown, _stroke(const Color(0xFFB97A08).withValues(alpha: 0.7), 2.5));
        for (final at in [
          const Offset(100, 16),
          const Offset(150, 6),
          const Offset(200, 16)
        ]) {
          canvas.drawCircle(at, 7, _fill(const Color(0xFFFFC93C)));
        }
        const gems = [Color(0xFFE84A4A), Color(0xFF35C4D8), Color(0xFF9B6BF3)];
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(_heart(Offset(122.0 + i * 28, 56), 8),
              _fill(gems[i]));
        }
      case 3: // straw sun hat with a flower
        final brim = Rect.fromCenter(
            center: const Offset(150, 60), width: 172, height: 34);
        canvas.drawOval(
            brim,
            _linear(brim, const [Color(0xFFFFE9A8), Color(0xFFF2C94C)]));
        const dome = Rect.fromLTWH(102, 2, 96, 84);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFFFFF3C4), Color(0xFFF2C94C)]));
        canvas.drawRect(const Rect.fromLTWH(104, 44, 92, 13),
            _fill(const Color(0xFFFF6B9D)));
        for (var i = 0; i < 5; i++) {
          final a = i * math.pi * 2 / 5;
          canvas.drawCircle(
              Offset(202 + math.cos(a) * 12, 38 + math.sin(a) * 12), 9,
              _fill(const Color(0xFFFF8FB3)));
        }
        canvas.drawCircle(const Offset(202, 38), 7.5,
            _fill(const Color(0xFFFFC93C)));
      case 4: // ribbed beanie with pompom
        const dome = Rect.fromLTWH(92, 0, 116, 96);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFF7FB6F5), Color(0xFF3E8FE0)]));
        canvas.save();
        canvas.clipPath(Path()..addArc(dome, math.pi, math.pi));
        final ribs =
            _stroke(const Color(0xFF2B6CB8).withValues(alpha: 0.55), 4);
        for (var x = 108.0; x < 196; x += 14) {
          canvas.drawLine(Offset(x, -2), Offset(x, 52), ribs);
        }
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(88, 40, 124, 24), const Radius.circular(12)),
          _linear(const Rect.fromLTWH(88, 40, 124, 24),
              const [Color(0xFF5EA9EC), Color(0xFF2B6CB8)]),
        );
        for (final at in [
          const Offset(138, -8),
          const Offset(152, -14),
          const Offset(164, -6),
          const Offset(150, -2),
        ]) {
          canvas.drawCircle(at, 11, _fill(Colors.white));
        }
        canvas.drawCircle(const Offset(146, -10), 4,
            _fill(const Color(0xFFDFF3FF)));
      default: // pirate-ish bandana with a paw emblem
        const dome = Rect.fromLTWH(90, 2, 120, 94);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFFFF7A6B), Color(0xFFD93A2B)]));
        canvas.save();
        canvas.clipPath(Path()..addArc(dome, math.pi, math.pi));
        for (var row = 0; row < 3; row++) {
          for (var col = 0; col < 5; col++) {
            canvas.drawCircle(
                Offset(104.0 + col * 24 + (row.isOdd ? 12 : 0), 14.0 + row * 16),
                3.4,
                _fill(Colors.white.withValues(alpha: 0.65)));
          }
        }
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(90, 42, 120, 17), const Radius.circular(8)),
          _fill(const Color(0xFFB92A1E)),
        );
        // Knot and tails at the side.
        canvas.drawCircle(const Offset(212, 50), 10,
            _fill(const Color(0xFFD93A2B)));
        final tails = Path()
          ..moveTo(216, 56)
          ..lineTo(234, 92)
          ..lineTo(220, 88)
          ..lineTo(212, 98)
          ..lineTo(206, 60)
          ..close();
        canvas.drawPath(tails, _fill(const Color(0xFFC23327)));
        // White paw emblem.
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 30), width: 21, height: 16),
          _fill(Colors.white),
        );
        for (var i = -1; i <= 1; i++) {
          canvas.drawCircle(Offset(150 + i * 11.0, 17), 5, _fill(Colors.white));
        }
    }
  }

  @override
  bool shouldRepaint(CatPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// Pip, the tiny purple sidekick
// ---------------------------------------------------------------------------

/// Pose state for Pip. [hop] is pixels upward in Pip space,
/// [wave] 0..1 raises his right arm, [lookX] -1..1 shifts the pupils.
class SidekickPose {
  const SidekickPose({
    this.eyeOpen = 1,
    this.hop = 0,
    this.tilt = 0,
    this.mouthOpen = 0,
    this.wave = 0,
    this.lookX = 0,
  });

  final double eyeOpen;
  final double hop;
  final double tilt;
  final double mouthOpen;
  final double wave;
  final double lookX;
}

class SidekickPainter extends CustomPainter {
  SidekickPainter(this.pose);

  final SidekickPose pose;

  static const Color bodyLight = Color(0xFFC4A6FF);
  static const Color body = Color(0xFF9B6BF3);
  static const Color bodyDark = Color(0xFF7443D6);
  static const Color belly = Color(0xFFF3E9FF);
  static const Color ink = Color(0xFF35205E);

  @override
  void paint(Canvas canvas, Size size) {
    // Pip space is 160 x 180, scaled to fit and centred.
    final scale = math.min(size.width / 160, size.height / 180);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);

    final hop = pose.hop.clamp(0.0, 60.0);
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(0, 82), width: 92 - hop * 0.55, height: 16),
      _fill(Colors.black.withValues(alpha: math.max(0.06, 0.18 - hop * 0.002))),
    );

    canvas.translate(0, -pose.hop);
    canvas.rotate(pose.tilt);
    canvas.translate(-80, -90);

    _feet(canvas);
    _arm(canvas, -1, 0);
    _body(canvas);
    _arm(canvas, 1, _c01(pose.wave));
    _headDetails(canvas);
    _face(canvas);
  }

  Paint _bodyPaint(Rect rect) => _radial(rect, const [bodyLight, body, bodyDark],
      stops: const [0.0, 0.55, 1.0]);

  void _feet(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      final rect =
          Rect.fromCenter(center: Offset(80 + side * 27, 164), width: 40, height: 19);
      canvas.drawOval(rect, _bodyPaint(rect));
      for (var i = -1; i <= 1; i++) {
        canvas.drawCircle(Offset(80 + side * 27 + i * 10, 160), 3.4,
            _fill(const Color(0xFFFFC2D4)));
      }
    }
  }

  void _arm(Canvas canvas, double side, double wave) {
    final rest = side * 0.85;
    final raised = -side * 2.5;
    canvas.save();
    canvas.translate(80 + side * 47, 104);
    canvas.rotate(rest + (raised - rest) * wave);
    final rect = Rect.fromLTWH(-8, 0, 16, 34);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        _bodyPaint(rect));
    canvas.drawCircle(const Offset(0, 36), 10, _fill(body));
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(Offset(i * 6.0, 31), 2.8,
          _fill(const Color(0xFFFFC2D4)));
    }
    canvas.restore();
  }

  void _body(Canvas canvas) {
    final rect =
        Rect.fromCenter(center: const Offset(80, 104), width: 112, height: 122);
    canvas.drawOval(rect, _bodyPaint(rect));
    canvas.drawOval(rect, _stroke(bodyDark.withValues(alpha: 0.45), 2.5));
    // Spots.
    for (final at in [
      const Offset(44, 78),
      const Offset(118, 88),
      const Offset(104, 60),
    ]) {
      canvas.drawCircle(
          at, 7, _fill(bodyDark.withValues(alpha: 0.35)));
    }
    // Cream belly patch with a tiny star.
    final bellyRect =
        Rect.fromCenter(center: const Offset(80, 128), width: 62, height: 58);
    canvas.drawOval(
        bellyRect, _radial(bellyRect, const [Colors.white, belly]));
    canvas.drawPath(_star(const Offset(80, 128), 11, 0.2),
        _fill(const Color(0xFFFFC93C)));
    // Gloss.
    canvas.drawOval(const Rect.fromLTWH(42, 52, 44, 30),
        _fill(Colors.white.withValues(alpha: 0.3)));
  }

  void _headDetails(Canvas canvas) {
    // Tiny horns.
    for (final side in [-1.0, 1.0]) {
      final horn = Path()
        ..moveTo(80 + side * 34, 52)
        ..quadraticBezierTo(80 + side * 52, 34, 80 + side * 50, 16)
        ..quadraticBezierTo(80 + side * 38, 28, 80 + side * 24, 40)
        ..close();
      canvas.drawPath(
          horn,
          _linear(Rect.fromLTWH(side < 0 ? 28 : 102, 14, 30, 40),
              const [Color(0xFFFFE9A8), Color(0xFFF0A81E)]));
    }
    // Antenna with a star on top.
    final stalk = Path()
      ..moveTo(80, 46)
      ..quadraticBezierTo(86, 28, 96, 20);
    canvas.drawPath(stalk, _stroke(bodyDark, 4.5));
    final star = _star(const Offset(100, 15), 13, 0.3);
    canvas.drawPath(star, _fill(const Color(0xFFFFC93C)));
    canvas.drawPath(star, _stroke(const Color(0xFFF07F13), 2.2));
  }

  void _face(Canvas canvas) {
    final open = _c01(pose.eyeOpen);
    final look = pose.lookX.clamp(-1.0, 1.0) * 4.5;
    // One big eye, one small eye — Pip's signature look.
    _eye(canvas, const Offset(62, 84), 21, open, look);
    _eye(canvas, const Offset(103, 88), 12.5, open, look * 0.7);

    // Blush + freckles.
    for (final dx in [-38.0, 38.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(80 + dx, 108), width: 24, height: 15),
        _fill(const Color(0xFFFF9FB2).withValues(alpha: 0.55)),
      );
    }
    for (final at in [
      const Offset(52, 104),
      const Offset(60, 110),
      const Offset(104, 106),
    ]) {
      canvas.drawCircle(at, 1.9, _fill(bodyDark.withValues(alpha: 0.7)));
    }

    // Cheeky grin with one tooth; opens with mouthOpen.
    final mouthH = 8 + _c01(pose.mouthOpen) * 22;
    final grin = Path()
      ..moveTo(56, 112)
      ..quadraticBezierTo(80, 122 + mouthH, 106, 110)
      ..quadraticBezierTo(82, 118, 56, 112)
      ..close();
    canvas.drawPath(grin, _fill(const Color(0xFF6E2434)));
    canvas.save();
    canvas.clipPath(grin);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(70, 110, 13, 13), const Radius.circular(3)),
      _fill(Colors.white),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(82, 120 + mouthH * 0.75), width: 26, height: 13),
      _fill(const Color(0xFFFF8FA3)),
    );
    canvas.restore();
    canvas.drawPath(grin, _stroke(ink.withValues(alpha: 0.6), 2.6));
  }

  void _eye(Canvas canvas, Offset center, double r, double open, double look) {
    final rect = Rect.fromCenter(center: center, width: r * 2, height: r * 2.25);
    if (open < 0.13) {
      canvas.drawArc(
        Rect.fromCenter(center: center, width: r * 1.7, height: r * 1.2),
        math.pi + 0.35,
        math.pi - 0.7,
        false,
        _stroke(ink, 4.5),
      );
      return;
    }
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawOval(rect, _fill(Colors.white));
    final iris = Offset(center.dx + look, center.dy + 1);
    final irisRect =
        Rect.fromCenter(center: iris, width: r * 1.05, height: r * 1.2);
    canvas.drawOval(
      irisRect,
      _radial(irisRect,
          const [Color(0xFF7FE3D0), Color(0xFF14B8A6), Color(0xFF0B6E63)],
          center: const Alignment(-0.25, -0.45),
          stops: const [0.0, 0.55, 1.0]),
    );
    canvas.drawOval(
      Rect.fromCenter(center: iris, width: r * 0.52, height: r * 0.68),
      _fill(const Color(0xFF10201C)),
    );
    canvas.drawCircle(iris + Offset(-r * 0.18, -r * 0.3), r * 0.2,
        _fill(Colors.white));
    canvas.drawCircle(iris + Offset(r * 0.2, r * 0.24), r * 0.11,
        _fill(Colors.white.withValues(alpha: 0.9)));
    if (open < 0.98) {
      final lidBottom = rect.top + (1 - open) * rect.height;
      final lid = Path()
        ..moveTo(rect.left - 2, rect.top - 2)
        ..lineTo(rect.right + 2, rect.top - 2)
        ..lineTo(rect.right + 2, lidBottom)
        ..quadraticBezierTo(center.dx, lidBottom + r * 0.3, rect.left - 2, lidBottom)
        ..close();
      canvas.drawPath(lid, _fill(body));
      final edge = Path()
        ..moveTo(rect.left + 1, lidBottom)
        ..quadraticBezierTo(
            center.dx, lidBottom + r * 0.3, rect.right - 1, lidBottom);
      canvas.drawPath(edge, _stroke(ink, 3.8));
    }
    canvas.restore();
    canvas.drawArc(rect, math.pi * 1.05, math.pi * 0.9, false, _stroke(ink, 4.2));
  }

  @override
  bool shouldRepaint(SidekickPainter oldDelegate) => true;
}
