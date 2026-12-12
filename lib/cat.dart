import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Original vector art for the talking-cat game, drawn entirely with
/// [CustomPainter] paths, ovals and gradients. No existing character was
/// copied: "Mimi" the orange tabby kitten and her tiny purple sidekick
/// "Pip" were designed for this game.
///
/// Mimi is painted in a 300 x 360 cat space, Pip in a 160 x 180 space;
/// both are scaled to fit whatever size they are given.
///
/// Realism comes from layering: soft gradient fur masses, blurred tabby
/// stripes, then ~1700 short precomputed fur strokes (seeded once, never
/// generated during paint) clipped to each body part, plus rim light and
/// ambient-occlusion shadows.

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

int _idx6(int v) => ((v % 6) + 6) % 6;

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Soft-edged fill (blush, AO shadows, washes).
Paint _softFill(Color color, double blur) => Paint()
  ..color = color
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

/// Soft-edged stroke (tabby stripes, rim light, fabric folds).
Paint _softStroke(Color color, double width, double blur) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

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
// Precomputed fur strokes
//
// Every stroke is generated exactly once (seeded, deterministic) into a
// static list; paint() only draws lines. Stroke colour/alpha/width are
// quantised into 30 shared Paint buckets so painting allocates nothing
// per stroke.
// ---------------------------------------------------------------------------

class _FurStroke {
  const _FurStroke(this.x, this.y, this.ex, this.ey, this.bucket);

  final double x;
  final double y;
  final double ex; // end point (start + direction * length)
  final double ey;
  final int bucket; // index into _furPaints
}

List<Paint> _makeFurPaints() {
  const alphas = [0.06, 0.11, 0.16, 0.21, 0.27];
  const widths = [1.1, 1.7, 2.4];
  final paints = <Paint>[];
  for (final light in [false, true]) {
    final base = light ? const Color(0xFFFFDCA6) : const Color(0xFFB95E14);
    for (final a in alphas) {
      for (final w in widths) {
        paints.add(_stroke(base.withValues(alpha: a), w));
      }
    }
  }
  return paints;
}

final List<Paint> _furPaints = _makeFurPaints();

int _furBucket(bool light, double alpha, double width) {
  final a = ((alpha - 0.05) / 0.055).round().clamp(0, 4);
  final w = width < 1.4 ? 0 : (width < 2.0 ? 1 : 2);
  return (light ? 15 : 0) + a * 3 + w;
}

void _drawFur(Canvas canvas, List<_FurStroke> strokes) {
  for (final s in strokes) {
    canvas.drawLine(Offset(s.x, s.y), Offset(s.ex, s.ey), _furPaints[s.bucket]);
  }
}

/// Fur strokes scattered in an ellipse. [mode] picks the flow direction:
/// 0 = head (sweeps back on the crown, down-out on the cheeks),
/// 1 = body/arm (down and slightly out), 2 = cream (mostly straight down),
/// 3 = neck ruff (outward and down), 4 = ear (up and out).
List<_FurStroke> _ellipseFur({
  required double cx,
  required double cy,
  required double rx,
  required double ry,
  required int count,
  required int seed,
  required int mode,
  double lightRatio = 0.45,
}) {
  final rng = math.Random(seed);
  final out = <_FurStroke>[];
  while (out.length < count) {
    final a = rng.nextDouble() * math.pi * 2;
    final r = math.sqrt(rng.nextDouble());
    final x = cx + math.cos(a) * rx * r;
    final y = cy + math.sin(a) * ry * r;
    final nx = (x - cx) / rx;
    final ny = (y - cy) / ry;
    double dx;
    double dy;
    if (mode == 0) {
      dx = nx * 0.9;
      dy = ny < -0.2 ? ny * 0.45 : 0.8;
    } else if (mode == 2) {
      dx = nx * 0.35;
      dy = 1;
    } else if (mode == 3) {
      dx = nx * 1.1;
      dy = ny > 0 ? 1.0 : 0.45;
    } else if (mode == 4) {
      dx = nx * 0.55;
      dy = -1;
    } else {
      dx = nx * 0.55;
      dy = 1;
    }
    // Jitter the flow direction a little so strokes don't look combed.
    final ja = (rng.nextDouble() - 0.5) * 0.55;
    final cosJ = math.cos(ja);
    final sinJ = math.sin(ja);
    final jx = dx * cosJ - dy * sinJ;
    final jy = dx * sinJ + dy * cosJ;
    final len = math.sqrt(jx * jx + jy * jy);
    final strokeLen = 4 + rng.nextDouble() * 6.5;
    out.add(_FurStroke(
      x,
      y,
      x + jx / len * strokeLen,
      y + jy / len * strokeLen,
      _furBucket(rng.nextDouble() < lightRatio, 0.05 + rng.nextDouble() * 0.22,
          1.0 + rng.nextDouble() * 1.5),
    ));
  }
  return out;
}

/// Point on the tail spine (local tail space): a quadratic curve from the
/// base (0,0) sweeping right and up to the tip (50,-108).
Offset _tailPoint(double t) {
  final u = 1 - t;
  return Offset(
    2 * u * t * 60 + t * t * 50,
    2 * u * t * -16 + t * t * -108,
  );
}

/// Tail fur: strokes along the spine, flowing outward and toward the tip.
List<_FurStroke> _tailFur() {
  final rng = math.Random(42);
  final out = <_FurStroke>[];
  while (out.length < 240) {
    final t = rng.nextDouble();
    final p = _tailPoint(t);
    final ahead = _tailPoint(math.min(1, t + 0.02));
    var tx = ahead.dx - p.dx;
    var ty = ahead.dy - p.dy;
    final tl = math.sqrt(tx * tx + ty * ty);
    tx /= tl;
    ty /= tl;
    final radius = 16 - 4 * t;
    final offset = (rng.nextDouble() * 2 - 1) * radius * 0.92;
    final x = p.dx - ty * offset;
    final y = p.dy + tx * offset;
    final side = offset >= 0 ? 1.0 : -1.0;
    var dx = -ty * side * 0.8 + tx * 0.55;
    var dy = tx * side * 0.8 + ty * 0.55;
    final dl = math.sqrt(dx * dx + dy * dy);
    dx /= dl;
    dy /= dl;
    final strokeLen = 5 + rng.nextDouble() * 6;
    out.add(_FurStroke(
      x,
      y,
      x + dx * strokeLen,
      y + dy * strokeLen,
      _furBucket(rng.nextDouble() < 0.45, 0.05 + rng.nextDouble() * 0.22,
          1.1 + rng.nextDouble() * 1.5),
    ));
  }
  return out;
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

  // Deep orange tabby palette, cream underside.
  static const Color furLight = Color(0xFFF7BE72);
  static const Color fur = Color(0xFFE8892B);
  static const Color furDark = Color(0xFFC96A16);
  static const Color stripe = Color(0xFFA8540E);
  static const Color cream = Color(0xFFFFF1DC);
  static const Color creamShadow = Color(0xFFF3D9B0);
  static const Color pink = Color(0xFFFF9FB2);
  static const Color deepPink = Color(0xFFF2708C);
  static const Color ink = Color(0xFF3E2410);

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

  // Static fur fields, generated once with seeded Random(42)-family seeds.
  static final List<_FurStroke> _headFur = _ellipseFur(
      cx: 150, cy: 120, rx: 86, ry: 72, count: 620, seed: 42, mode: 0);
  static final List<_FurStroke> _muzzleFur = _ellipseFur(
      cx: 150, cy: 164, rx: 50, ry: 32, count: 150, seed: 43, mode: 2,
      lightRatio: 0.78);
  static final List<_FurStroke> _bodyFur = _ellipseFur(
      cx: 150, cy: 274, rx: 74, ry: 74, count: 300, seed: 44, mode: 1);
  static final List<_FurStroke> _bellyFur = _ellipseFur(
      cx: 150, cy: 320, rx: 44, ry: 30, count: 110, seed: 45, mode: 2,
      lightRatio: 0.78);
  static final List<_FurStroke> _ruffFur = _ellipseFur(
      cx: 150, cy: 204, rx: 76, ry: 30, count: 180, seed: 46, mode: 3,
      lightRatio: 0.62);
  static final List<_FurStroke> _tailFurStrokes = _tailFur();
  static final List<_FurStroke> _armFur = _ellipseFur(
      cx: 0, cy: 44, rx: 14, ry: 34, count: 90, seed: 47, mode: 1);
  static final List<_FurStroke> _earFur = _ellipseFur(
      cx: 0, cy: -16, rx: 24, ry: 34, count: 60, seed: 48, mode: 4);
  static final List<_FurStroke> _footFur = _ellipseFur(
      cx: 0, cy: 0, rx: 28, ry: 12, count: 60, seed: 49, mode: 1);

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
      _softFill(
          Colors.black.withValues(alpha: math.max(0.06, 0.19 - hop * 0.0016)),
          6),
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
    _legsAndFeet(canvas, walk);
    _bodyAndShirt(canvas, shirt, shirtBase, shirtDark);
    _arm(canvas, -1, _c01(pose.leftPawRaise), walk, shirtBase, shirtDark);
    _arm(canvas, 1, _c01(pose.pawRaise), walk, shirtBase, shirtDark);
    _neckRuff(canvas);
    _ears(canvas, angryAmt);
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

  Paint _furPaint(Rect rect) => _radial(
      rect, const [furLight, fur, furDark],
      stops: const [0.0, 0.55, 1.0]);

  Paint _creamPaint(Rect rect) => _radial(
      rect, const [Colors.white, cream, creamShadow],
      stops: const [0.0, 0.6, 1.0]);

  // ---- tail: thick fluffy curve, ringed stripes, cream tip
  Path _tailOutline() {
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i <= 20; i++) {
      final t = i / 20;
      final p = _tailPoint(t);
      final ahead = _tailPoint(math.min(1, t + 0.02));
      var tx = ahead.dx - p.dx;
      var ty = ahead.dy - p.dy;
      final tl = math.sqrt(tx * tx + ty * ty);
      tx /= tl;
      ty /= tl;
      final r = 17 - 4.5 * t;
      left.add(Offset(p.dx - ty * r, p.dy + tx * r));
      right.add(Offset(p.dx + ty * r, p.dy - tx * r));
    }
    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    // Rounded tip.
    final tip = _tailPoint(1);
    path.quadraticBezierTo(tip.dx + 4, tip.dy - 13, right.last.dx, right.last.dy);
    for (final p in right.reversed.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  void _tail(Canvas canvas, double walk) {
    canvas.save();
    canvas.translate(210, 318);
    canvas.rotate(-0.1 + pose.tailAngle + walk * 0.1);
    final tail = _tailOutline();
    canvas.drawPath(
      tail,
      _linear(const Rect.fromLTWH(-20, -125, 95, 135),
          const [furDark, fur, furLight],
          begin: Alignment.bottomLeft, end: Alignment.topRight),
    );
    canvas.save();
    canvas.clipPath(tail);
    // Cream tip.
    canvas.drawCircle(_tailPoint(1), 15, _creamPaint(
        Rect.fromCircle(center: _tailPoint(1), radius: 15)));
    // Soft ring stripes across the tail.
    final band = _softStroke(stripe.withValues(alpha: 0.38), 8, 3);
    for (final t in [0.3, 0.5, 0.7]) {
      final p = _tailPoint(t);
      final ahead = _tailPoint(t + 0.02);
      var tx = ahead.dx - p.dx;
      var ty = ahead.dy - p.dy;
      final tl = math.sqrt(tx * tx + ty * ty);
      tx /= tl;
      ty /= tl;
      final r = 17 - 4.5 * t;
      canvas.drawLine(Offset(p.dx + ty * r, p.dy - tx * r),
          Offset(p.dx - ty * r, p.dy + tx * r), band);
    }
    _drawFur(canvas, _tailFurStrokes);
    // Shading along the underside.
    canvas.drawOval(const Rect.fromLTWH(-14, -46, 60, 62),
        _softFill(furDark.withValues(alpha: 0.3), 8));
    canvas.restore();
    // Rim light down the outer (right) edge.
    final rim = Path();
    for (var i = 4; i <= 20; i++) {
      final t = i / 20;
      final p = _tailPoint(t);
      final ahead = _tailPoint(math.min(1, t + 0.02));
      var tx = ahead.dx - p.dx;
      var ty = ahead.dy - p.dy;
      final tl = math.sqrt(tx * tx + ty * ty);
      tx /= tl;
      ty /= tl;
      final r = 16 - 4.5 * t;
      final q = Offset(p.dx + ty * r, p.dy - tx * r);
      if (i == 4) {
        rim.moveTo(q.dx, q.dy);
      } else {
        rim.lineTo(q.dx, q.dy);
      }
    }
    canvas.drawPath(
        rim, _softStroke(const Color(0xFFFFE3B3).withValues(alpha: 0.55), 3, 2.5));
    canvas.restore();
  }

  // ---- haunches, legs and feet with toes; feet lift while walking
  void _legsAndFeet(Canvas canvas, double walk) {
    for (final side in [-1.0, 1.0]) {
      // Haunch / thigh bulging at the body's lower sides.
      canvas.save();
      canvas.translate(150 + side * 58, 306);
      canvas.rotate(side * 0.5);
      const thigh = Rect.fromLTWH(-24, -40, 48, 80);
      canvas.drawOval(thigh, _furPaint(thigh));
      canvas.save();
      canvas.clipPath(Path()..addOval(thigh));
      canvas.drawArc(const Rect.fromLTWH(-26, -18, 52, 30), 0.4, 2.3, false,
          _softStroke(stripe.withValues(alpha: 0.32), 7, 3));
      canvas.drawArc(const Rect.fromLTWH(-26, 8, 52, 30), 0.4, 2.3, false,
          _softStroke(stripe.withValues(alpha: 0.32), 7, 3));
      canvas.restore();
      canvas.restore();

      final lift = math.max(0.0, side < 0 ? walk : -walk) * 12;
      canvas.save();
      canvas.translate(150 + side * 46, 338 - lift);
      const foot = Rect.fromLTWH(-31, -13, 62, 26);
      canvas.drawOval(foot, _furPaint(foot));
      canvas.save();
      canvas.clipPath(Path()..addOval(foot));
      _drawFur(canvas, _footFur);
      // Cream toes front.
      canvas.drawOval(const Rect.fromLTWH(-30, -2, 60, 22),
          _softFill(cream.withValues(alpha: 0.55), 4));
      canvas.restore();
      // Toe separation lines.
      final toe = _stroke(furDark.withValues(alpha: 0.55), 2.2);
      for (final dx in [-11.0, 0.0, 11.0]) {
        canvas.drawLine(Offset(dx, 12), Offset(dx, 3), toe);
      }
      canvas.drawOval(foot, _stroke(furDark.withValues(alpha: 0.3), 2));
      canvas.restore();
    }
  }

  // ---- body: pear torso, cream belly, T-shirt with fabric shading
  Path _bodyPath() {
    return Path()
      ..moveTo(150, 196)
      ..cubicTo(104, 196, 78, 228, 79, 272)
      ..cubicTo(80, 318, 108, 342, 150, 342)
      ..cubicTo(192, 342, 220, 318, 221, 272)
      ..cubicTo(222, 228, 196, 196, 150, 196)
      ..close();
  }

  void _bodyAndShirt(
      Canvas canvas, int shirt, Color shirtBase, Color shirtDark) {
    final body = _bodyPath();
    canvas.drawPath(body, _furPaint(const Rect.fromLTWH(74, 192, 152, 154)));
    canvas.save();
    canvas.clipPath(body);
    // Flank stripes.
    final band = _softStroke(stripe.withValues(alpha: 0.34), 8, 3);
    for (final y in [288.0, 310.0]) {
      canvas.drawArc(Rect.fromLTWH(58, y - 16, 54, 34), 2.7, 1.0, false, band);
      canvas.drawArc(Rect.fromLTWH(188, y - 16, 54, 34), -0.55, 1.0, false, band);
    }
    _drawFur(canvas, _bodyFur);
    // Cream belly with a jagged fur-edge top boundary.
    final belly = Path()..moveTo(104, 316);
    for (var i = 0; i <= 8; i++) {
      final x = 104.0 + i * 11.5;
      final y = 302 - math.sin(i / 8 * math.pi) * 12 + (i.isOdd ? 5 : -3);
      belly.lineTo(x, y);
    }
    belly
      ..cubicTo(200, 322, 182, 344, 150, 344)
      ..cubicTo(118, 344, 100, 330, 104, 316)
      ..close();
    canvas.drawPath(belly, _creamPaint(const Rect.fromLTWH(100, 288, 100, 58)));
    canvas.save();
    canvas.clipPath(belly);
    _drawFur(canvas, _bellyFur);
    canvas.restore();
    // AO at the belly base and body sides.
    canvas.drawOval(const Rect.fromLTWH(96, 322, 108, 30),
        _softFill(furDark.withValues(alpha: 0.28), 7));
    canvas.drawOval(const Rect.fromLTWH(196, 220, 34, 110),
        _softFill(furDark.withValues(alpha: 0.22), 8));
    canvas.restore();

    // T-shirt torso with scooped collar and curved hem.
    final tee = Path()
      ..moveTo(94, 216)
      ..cubicTo(108, 202, 126, 218, 150, 218)
      ..cubicTo(174, 218, 192, 202, 206, 216)
      ..cubicTo(218, 242, 220, 270, 215, 294)
      ..cubicTo(182, 304, 118, 304, 85, 294)
      ..cubicTo(80, 270, 82, 242, 94, 216)
      ..close();
    canvas.drawPath(
      tee,
      _radial(const Rect.fromLTWH(78, 198, 144, 110),
          [Color.lerp(shirtBase, Colors.white, 0.38) ?? shirtBase, shirtBase, shirtDark],
          stops: const [0.0, 0.55, 1.0]),
    );
    canvas.save();
    canvas.clipPath(tee);
    _shirtDesign(canvas, shirt, shirtDark);
    // Fabric folds: soft curved shadow + highlight pairs.
    final fold = _softStroke(shirtDark.withValues(alpha: 0.35), 5, 3);
    final foldLight = _softStroke(Colors.white.withValues(alpha: 0.28), 4, 3);
    for (final dx in [-44.0, -18.0, 22.0, 46.0]) {
      final f = Path()
        ..moveTo(150 + dx, 228)
        ..quadraticBezierTo(150 + dx * 1.12, 262, 150 + dx * 0.92, 296);
      canvas.drawPath(f, fold);
      canvas.drawPath(f.shift(const Offset(4, 0)), foldLight);
    }
    // Hem band + stitching.
    canvas.drawRect(const Rect.fromLTWH(78, 286, 144, 20),
        _fill(shirtDark.withValues(alpha: 0.5)));
    final stitch = _stroke(Colors.white.withValues(alpha: 0.75), 2.2);
    for (var x = 92.0; x < 204; x += 13) {
      canvas.drawLine(Offset(x, 290), Offset(x + 7, 290), stitch);
    }
    // Sheen down the left, AO under the chest on the right.
    canvas.drawOval(const Rect.fromLTWH(84, 208, 32, 92),
        _softFill(Colors.white.withValues(alpha: 0.2), 6));
    canvas.drawOval(const Rect.fromLTWH(186, 214, 36, 88),
        _softFill(Colors.black.withValues(alpha: 0.14), 7));
    canvas.restore();
    canvas.drawPath(tee, _stroke(shirtDark.withValues(alpha: 0.45), 2.5));
    // Collar ribbing.
    final collar = Path()
      ..moveTo(108, 206)
      ..cubicTo(126, 224, 174, 224, 192, 206);
    canvas.drawPath(collar, _stroke(shirtDark, 10));
    final rib = _stroke(Colors.white.withValues(alpha: 0.3), 1.8);
    for (var i = 0; i <= 8; i++) {
      final t = i / 8;
      final x = 112 + t * 76;
      final y = 208 + math.sin(t * math.pi) * 11;
      canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), rib);
    }
    // Rim light on the body's right edge.
    final rim = Path()
      ..moveTo(216, 238)
      ..cubicTo(222, 272, 214, 306, 192, 328);
    canvas.drawPath(
        rim, _softStroke(const Color(0xFFFFE3B3).withValues(alpha: 0.45), 3, 2.5));
  }

  void _shirtDesign(Canvas canvas, int shirt, Color shirtDark) {
    const center = Offset(150, 256);
    switch (shirt) {
      case 0: // red: cream chest stripe + pocket
        canvas.drawRect(const Rect.fromLTWH(78, 240, 144, 16),
            _fill(cream.withValues(alpha: 0.92)));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(172, 262, 25, 23), const Radius.circular(5)),
          _fill(shirtDark.withValues(alpha: 0.8)),
        );
      case 1: // teal: polka dots
        for (var row = 0; row < 4; row++) {
          for (var col = 0; col < 5; col++) {
            canvas.drawCircle(
              Offset(98.0 + col * 27 + (row.isOdd ? 13 : 0), 228.0 + row * 20),
              6.2,
              _fill(cream.withValues(alpha: 0.85)),
            );
          }
        }
      case 2: // yellow: big orange star
        canvas.drawPath(_star(center, 29, 0.12), _fill(const Color(0xFFF07F13)));
        canvas.drawPath(
            _star(center, 29, 0.12), _stroke(Colors.white.withValues(alpha: 0.8), 3));
      case 3: // purple: pink heart
        canvas.drawPath(_heart(center, 25), _fill(const Color(0xFFFF8FB3)));
        canvas.drawCircle(center + const Offset(-10, -9), 5,
            _fill(Colors.white.withValues(alpha: 0.75)));
      case 4: // blue: sailor stripes
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(Rect.fromLTWH(78, 232.0 + i * 22, 144, 10),
              _fill(Colors.white.withValues(alpha: 0.85)));
        }
      default: // pink: white daisy
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawOval(
            Rect.fromCenter(
                center: center + Offset(math.cos(a) * 16, math.sin(a) * 16),
                width: 18,
                height: 18),
            _fill(Colors.white.withValues(alpha: 0.95)),
          );
        }
        canvas.drawCircle(center, 9.5, _fill(const Color(0xFFFFC93C)));
        canvas.drawOval(
          Rect.fromCenter(
              center: center + const Offset(23, 21), width: 21, height: 11),
          _fill(const Color(0xFF58B368)),
        );
    }
  }

  // ---- one arm: T-shirt sleeve, fur forearm, paw with toes and pads.
  // side -1 = left, +1 = right; raise 0 rests on the belly, 1 waves up.
  void _arm(Canvas canvas, double side, double raise, double walk,
      Color shirtBase, Color shirtDark) {
    final rest = side * 0.5;
    final raised = -side * 2.45;
    var angle = rest + (raised - rest) * raise;
    angle += -side * walk * 0.32 * (1 - raise); // swing while walking
    canvas.save();
    canvas.translate(150 + side * 60, 226);
    canvas.rotate(angle);
    // AO where the arm meets the body.
    canvas.drawOval(const Rect.fromLTWH(-20, -6, 40, 34),
        _softFill(Colors.black.withValues(alpha: 0.16), 5));
    // Sleeve with a fold and hem band.
    final sleeve = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -9, 40, 40), const Radius.circular(18));
    canvas.drawRRect(
        sleeve,
        _linear(const Rect.fromLTWH(-20, -9, 40, 40),
            [Color.lerp(shirtBase, Colors.white, 0.3) ?? shirtBase, shirtDark]));
    canvas.save();
    canvas.clipRRect(sleeve);
    canvas.drawArc(const Rect.fromLTWH(-22, 2, 44, 26), 0.3, 2.4, false,
        _softStroke(shirtDark.withValues(alpha: 0.4), 4, 2.5));
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-20, 21, 40, 11), const Radius.circular(5)),
      _fill(shirtDark.withValues(alpha: 0.75)),
    );
    // Forearm + paw.
    const armRect = Rect.fromLTWH(-14, 14, 28, 52);
    canvas.drawRRect(RRect.fromRectAndRadius(armRect, const Radius.circular(14)),
        _furPaint(armRect));
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(armRect, const Radius.circular(14)));
    canvas.drawArc(const Rect.fromLTWH(-16, 30, 32, 22), 0.4, 2.3, false,
        _softStroke(stripe.withValues(alpha: 0.34), 6, 2.5));
    canvas.drawArc(const Rect.fromLTWH(-16, 48, 32, 22), 0.4, 2.3, false,
        _softStroke(stripe.withValues(alpha: 0.3), 6, 2.5));
    _drawFur(canvas, _armFur);
    canvas.restore();
    final paw = Rect.fromCenter(center: const Offset(0, 70), width: 35, height: 32);
    canvas.drawOval(paw, _furPaint(paw));
    canvas.save();
    canvas.clipPath(Path()..addOval(paw));
    canvas.drawOval(const Rect.fromLTWH(-17, 66, 34, 22),
        _softFill(cream.withValues(alpha: 0.5), 4));
    canvas.restore();
    canvas.drawOval(paw, _stroke(furDark.withValues(alpha: 0.32), 2));
    // Toe lines; pink pads show as the paw raises toward the viewer.
    final toe = _stroke(furDark.withValues(alpha: 0.55), 2.1);
    for (final dx in [-9.0, 0.0, 9.0]) {
      canvas.drawLine(Offset(dx, 83), Offset(dx, 75), toe);
    }
    final padAlpha = 0.2 + 0.8 * raise;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 74), width: 14, height: 11),
      _fill(deepPink.withValues(alpha: 0.9 * padAlpha)),
    );
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(
          Offset(i * 10.5, 62), 4.3, _fill(pink.withValues(alpha: padAlpha)));
    }
    canvas.restore();
  }

  // ---- neck ruff: jagged cream-orange bib under the chin
  void _neckRuff(Canvas canvas) {
    final ruff = Path()
      ..moveTo(72, 182)
      ..quadraticBezierTo(150, 166, 228, 182);
    // Spiky lower edge, longest at the centre.
    for (var i = 0; i <= 12; i++) {
      final t = i / 12;
      final x = 228 - t * 156;
      final baseY = 192 + math.sin(t * math.pi) * 26;
      ruff.lineTo(x, baseY + (i.isEven ? 15 : 1));
    }
    ruff.close();
    canvas.drawPath(
      ruff,
      _linear(const Rect.fromLTWH(70, 168, 160, 66),
          const [furLight, cream, creamShadow]),
    );
    canvas.save();
    canvas.clipPath(ruff);
    _drawFur(canvas, _ruffFur);
    // AO cast by the chin onto the ruff.
    canvas.drawOval(const Rect.fromLTWH(104, 172, 92, 34),
        _softFill(furDark.withValues(alpha: 0.34), 7));
    canvas.restore();
  }

  // ---- ears (behind the head), twitching; flatten when angry
  void _ears(Canvas canvas, double angryAmt) {
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(150 + side * 58, 76);
      canvas.rotate(side * (0.3 + pose.earTwitch + angryAmt * 0.38));
      canvas.scale(1, 1 - angryAmt * 0.14);
      final ear = Path()
        ..moveTo(-26, 30)
        ..cubicTo(-30, -6, -20, -40, -2, -58)
        ..cubicTo(4, -62, 10, -58, 16, -44)
        ..cubicTo(26, -20, 28, 8, 24, 32)
        ..cubicTo(8, 22, -12, 22, -26, 30)
        ..close();
      canvas.drawPath(ear, _furPaint(const Rect.fromLTWH(-32, -64, 64, 98)));
      canvas.save();
      canvas.clipPath(ear);
      // Darker back-of-ear shading + a soft stripe near the tip.
      canvas.drawOval(Rect.fromLTWH(side < 0 ? -34 : 2, -64, 34, 96),
          _softFill(furDark.withValues(alpha: 0.35), 6));
      canvas.drawArc(const Rect.fromLTWH(-24, -60, 48, 30), 3.5, 2.3, false,
          _softStroke(stripe.withValues(alpha: 0.4), 6, 2.5));
      _drawFur(canvas, _earFur);
      canvas.restore();
      // Inner ear: pink shell with a shadowed depth.
      final inner = Path()
        ..moveTo(-15, 22)
        ..cubicTo(-18, -6, -11, -30, 1, -44)
        ..cubicTo(13, -30, 17, -4, 14, 24)
        ..cubicTo(4, 16, -7, 16, -15, 22)
        ..close();
      canvas.drawPath(
        inner,
        _radial(const Rect.fromLTWH(-18, -46, 36, 72),
            const [Color(0xFFFFD3DC), pink, Color(0xFFE87A93)]),
      );
      canvas.save();
      canvas.clipPath(inner);
      canvas.drawOval(const Rect.fromLTWH(-4, -30, 24, 56),
          _softFill(const Color(0xFFD95F7E).withValues(alpha: 0.4), 5));
      canvas.restore();
      // White inner-ear fur tufts: fanned fine strokes.
      final tuft = _stroke(Colors.white.withValues(alpha: 0.85), 2.1);
      final tuftShadow = _stroke(creamShadow.withValues(alpha: 0.8), 2.1);
      for (var i = 0; i < 9; i++) {
        final t = i / 8;
        final baseX = -11 + t * 22;
        final tipX = baseX * 0.55;
        final tipY = -6 - math.sin(t * math.pi) * 20;
        canvas.drawLine(Offset(baseX, 20), Offset(tipX, tipY), tuftShadow);
        canvas.drawLine(
            Offset(baseX - 1, 19), Offset(tipX - 1, tipY - 1), tuft);
      }
      canvas.drawPath(ear, _stroke(furDark.withValues(alpha: 0.35), 2.2));
      canvas.restore();
    }
  }

  // ---- head: ~42% of body height, cheek tufts, tabby markings, muzzle
  Path _headPath() {
    return Path()
      ..moveTo(150, 46)
      ..cubicTo(186, 46, 216, 64, 227, 94)
      ..cubicTo(233, 112, 232, 130, 225, 146)
      // Right cheek fur tufts (jagged edge).
      ..lineTo(240, 156)
      ..lineTo(223, 161)
      ..lineTo(236, 176)
      ..lineTo(217, 176)
      ..lineTo(225, 192)
      ..cubicTo(208, 198, 180, 203, 150, 203)
      ..cubicTo(120, 203, 92, 198, 75, 192)
      // Left cheek fur tufts.
      ..lineTo(83, 176)
      ..lineTo(64, 176)
      ..lineTo(77, 161)
      ..lineTo(60, 156)
      ..lineTo(75, 146)
      ..cubicTo(68, 130, 67, 112, 73, 94)
      ..cubicTo(84, 64, 114, 46, 150, 46)
      ..close();
  }

  void _head(Canvas canvas, double angryAmt) {
    final head = _headPath();
    canvas.drawPath(head, _furPaint(const Rect.fromLTWH(60, 42, 180, 164)));
    canvas.save();
    canvas.clipPath(head);

    // Spicy flush washes over the whole face.
    final spicyAmt =
        math.max(_c01(pose.spicy), pose.expression == 9 ? 0.65 : 0.0);
    if (spicyAmt > 0) {
      canvas.drawRect(const Rect.fromLTWH(60, 42, 180, 164),
          _softFill(const Color(0xFFFF3B30).withValues(alpha: spicyAmt * 0.18), 10));
    }

    // Tabby "M" marking on the forehead: soft blurred bands.
    final band = _softStroke(stripe.withValues(alpha: 0.42), 6.5, 2.8);
    final mMark = Path()
      ..moveTo(118, 52)
      ..quadraticBezierTo(126, 72, 134, 82)
      ..quadraticBezierTo(142, 66, 150, 60)
      ..quadraticBezierTo(158, 66, 166, 82)
      ..quadraticBezierTo(174, 72, 182, 52);
    canvas.drawPath(mMark, band);
    for (final dx in [-16.0, 0.0, 16.0]) {
      final s = Path()
        ..moveTo(150 + dx, 48)
        ..quadraticBezierTo(150 + dx * 1.15, 62, 150 + dx * 1.25, 76);
      canvas.drawPath(s, _softStroke(stripe.withValues(alpha: 0.36), 5.5, 2.5));
    }
    // Cheek stripes sweeping in from the sides.
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final y = 122.0 + i * 17;
        final s = Path()
          ..moveTo(150 + side * 84, y)
          ..quadraticBezierTo(
              150 + side * 62, y + 5, 150 + side * (44 - i * 4), y + 11);
        canvas.drawPath(
            s, _softStroke(stripe.withValues(alpha: 0.34), 6, 2.8));
      }
    }

    _drawFur(canvas, _headFur);

    // Cream muzzle: two lobes + chin, jagged fur-edge top boundary.
    final muzzle = Path()
      ..addOval(Rect.fromCenter(
          center: const Offset(126, 164), width: 58, height: 46))
      ..addOval(Rect.fromCenter(
          center: const Offset(174, 164), width: 58, height: 46))
      ..addOval(Rect.fromCenter(
          center: const Offset(150, 186), width: 52, height: 30));
    canvas.drawPath(muzzle, _creamPaint(const Rect.fromLTWH(96, 140, 108, 62)));
    // Fur-edge spikes where cream meets orange along the muzzle top.
    final spike = Path();
    for (var i = 0; i <= 12; i++) {
      final t = i / 12;
      final x = 102 + t * 96;
      final y = 152 - math.sin(t * math.pi) * 10;
      if (i == 0) {
        spike.moveTo(x, y + 8);
      }
      spike.lineTo(x, y - (i.isOdd ? 2 : 7));
      spike.lineTo(x + 4, y + 8);
    }
    spike.close();
    canvas.drawPath(spike, _fill(cream.withValues(alpha: 0.9)));
    canvas.save();
    canvas.clipPath(muzzle);
    _drawFur(canvas, _muzzleFur);
    // Soft shadow under the nose bridge and at the muzzle sides.
    canvas.drawOval(const Rect.fromLTWH(132, 140, 36, 22),
        _softFill(creamShadow.withValues(alpha: 0.55), 5));
    canvas.drawOval(const Rect.fromLTWH(94, 156, 26, 40),
        _softFill(furDark.withValues(alpha: 0.2), 6));
    canvas.drawOval(const Rect.fromLTWH(180, 156, 26, 40),
        _softFill(furDark.withValues(alpha: 0.2), 6));
    canvas.restore();

    // Blush, redder and stronger when angry or spicy.
    final blush = Color.lerp(pink, const Color(0xFFFF4040),
            math.max(angryAmt, _c01(pose.spicy))) ??
        pink;
    for (final dx in [-62.0, 62.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(150 + dx, 152), width: 38, height: 24),
        _softFill(blush.withValues(alpha: 0.3 + angryAmt * 0.34), 6),
      );
    }

    // Forehead sheen + jaw shading.
    canvas.drawOval(const Rect.fromLTWH(92, 50, 76, 42),
        _softFill(Colors.white.withValues(alpha: 0.2), 9));
    canvas.drawOval(const Rect.fromLTWH(96, 182, 108, 30),
        _softFill(furDark.withValues(alpha: 0.2), 8));
    canvas.restore();

    // Rim light along the right side of the head.
    final rim = Path()
      ..moveTo(206, 58)
      ..cubicTo(226, 76, 233, 104, 228, 134)
      ..cubicTo(226, 148, 222, 160, 214, 172);
    canvas.drawPath(rim,
        _softStroke(const Color(0xFFFFE3B3).withValues(alpha: 0.6), 3.2, 2.5));
    canvas.drawPath(head, _stroke(furDark.withValues(alpha: 0.28), 2));
  }

  // ---- eyes, brows, nose, mouth, whiskers
  void _face(Canvas canvas, double angryAmt) {
    _eye(canvas, const Offset(112, 118), -1, angryAmt);
    _eye(canvas, const Offset(188, 118), 1, angryAmt);
    _brows(canvas, angryAmt);
    _nose(canvas);
    _mouth(canvas);
    _whiskers(canvas);
  }

  /// Almond eye outline: pointed inner/outer corners, fuller upper lid.
  Path _almondPath(Offset c, double side, double hScale) {
    final inner = Offset(c.dx - side * 23, c.dy + 2);
    final outer = Offset(c.dx + side * 23, c.dy - 1);
    return Path()
      ..moveTo(inner.dx, inner.dy)
      ..cubicTo(c.dx - side * 10, c.dy - 20 * hScale, c.dx + side * 11,
          c.dy - 19 * hScale, outer.dx, outer.dy)
      ..cubicTo(c.dx + side * 11, c.dy + 14 * hScale, c.dx - side * 10,
          c.dy + 15 * hScale, inner.dx, inner.dy)
      ..close();
  }

  void _eye(Canvas canvas, Offset center, double side, double angryAmt) {
    final expr = pose.expression;
    var open = pose.sleeping ? 0.0 : _c01(pose.eyeOpen);
    if (expr == 4) open = math.min(open, 0.38); // sleepy half-lids
    if (expr == 6) open = 0; // sneeze squeeze
    if (expr == 8) open = math.min(open, 0.55); // sour squint
    if (expr == 9) open = math.min(open, 0.7); // spicy half-lids

    if (expr == 6) {
      // Scrunched >< eyes.
      final p = _stroke(ink, 5);
      final dir = -side;
      canvas.drawLine(
          center + Offset(-13 * dir, -9), center + Offset(11 * dir, 1), p);
      canvas.drawLine(
          center + Offset(11 * dir, 1), center + Offset(-13 * dir, 11), p);
      return;
    }
    if (open < 0.13 || expr == 1) {
      // Closed eye: happy upward arc when laughing/blinking, gentle
      // downward arc when sleeping or sleepy.
      final happy = expr == 1 || (!pose.sleeping && expr != 4);
      final lid = Path()
        ..moveTo(center.dx - 19, center.dy + (happy ? 4 : -2))
        ..quadraticBezierTo(center.dx, center.dy + (happy ? -15 : 13),
            center.dx + 19, center.dy + (happy ? 4 : -2));
      canvas.drawPath(lid, _stroke(ink, 5));
      // Lash flick at the outer corner + a faint lid fold above.
      canvas.drawLine(center + Offset(side * 18, happy ? 4 : -2),
          center + Offset(side * 24, happy ? -2 : 3), _stroke(ink, 3.8));
      final fold = Path()
        ..moveTo(center.dx - 16, center.dy - 13)
        ..quadraticBezierTo(
            center.dx, center.dy - 21, center.dx + 16, center.dy - 13);
      canvas.drawPath(
          fold, _stroke(furDark.withValues(alpha: 0.45), 2.2));
      return;
    }

    final hScale = expr == 7 ? 1.14 : 1.0; // surprised eyes open wider
    final almond = _almondPath(center, side, hScale);
    canvas.save();
    canvas.clipPath(almond);
    // Sclera: warm white, shaded at the corners.
    final eyeRect =
        Rect.fromCenter(center: center, width: 48, height: 42 * hScale);
    canvas.drawRect(
        eyeRect,
        _radial(eyeRect, const [Colors.white, Color(0xFFF3E4CE)],
            center: const Alignment(0, -0.3)));
    // Iris with radial gradient, limbal ring and striations.
    final look = Offset(
      pose.lookX.clamp(-1.0, 1.0) * 6.5,
      pose.lookY.clamp(-1.0, 1.0) * 4.5,
    );
    final irisCenter = center + look;
    final irisR = expr == 7 ? 16.5 : 15.0;
    final irisRect = Rect.fromCircle(center: irisCenter, radius: irisR);
    canvas.drawCircle(
      irisCenter,
      irisR,
      _radial(
        irisRect,
        const [
          Color(0xFFBDEBFF),
          Color(0xFF3FA9E0),
          Color(0xFF1668B4),
          Color(0xFF0B3D75),
        ],
        center: const Alignment(-0.2, -0.35),
        stops: const [0.0, 0.45, 0.82, 1.0],
      ),
    );
    // Radial striations in the iris.
    for (var i = 0; i < 28; i++) {
      final a = i * math.pi * 2 / 28;
      final inner = irisCenter + Offset(math.cos(a) * 4.5, math.sin(a) * 4.5);
      final outer =
          irisCenter + Offset(math.cos(a) * (irisR - 1.5), math.sin(a) * (irisR - 1.5));
      canvas.drawLine(
        inner,
        outer,
        _stroke(
            (i.isEven ? const Color(0xFFD8F4FF) : const Color(0xFF0B3D75))
                .withValues(alpha: 0.2),
            1.1),
      );
    }
    // Dark limbal ring.
    canvas.drawCircle(irisCenter, irisR - 1,
        _stroke(const Color(0xFF08294F).withValues(alpha: 0.75), 2.4));
    // Vertical-oval pupil; dilates a little as the lids lower, pinches
    // when surprised.
    final pupilW = expr == 7 ? 6.0 : 8.0 + (1 - open) * 3.5;
    canvas.drawOval(
      Rect.fromCenter(center: irisCenter, width: pupilW, height: irisR * 1.32),
      _fill(const Color(0xFF0A1420)),
    );
    // Double catchlights.
    canvas.drawCircle(irisCenter + const Offset(-5, -7), 4.4,
        _fill(Colors.white));
    canvas.drawCircle(irisCenter + const Offset(5.5, 6), 2.3,
        _fill(Colors.white.withValues(alpha: 0.9)));
    // Upper-lid shadow falling across the iris top.
    canvas.drawOval(
      Rect.fromCenter(
          center: center + Offset(0, -17 * hScale), width: 50, height: 20),
      _softFill(const Color(0xFF5A3410).withValues(alpha: 0.32), 4),
    );
    // Watery shine when crying.
    if (expr == 2) {
      canvas.drawOval(
        Rect.fromCenter(
            center: center + const Offset(0, 13), width: 36, height: 12),
        _softFill(const Color(0xFF9AD6FF).withValues(alpha: 0.8), 3),
      );
    }
    // Eyelid sliding down from the top (slanted when angry).
    if (open < 0.98) {
      final lidY = center.dy - 20 * hScale + (1 - open) * 38 * hScale;
      final innerY = lidY + angryAmt * 8;
      final outerY = lidY - angryAmt * 2;
      final lid = Path()
        ..moveTo(center.dx - side * 26, center.dy - 26)
        ..lineTo(center.dx + side * 26, center.dy - 26)
        ..lineTo(center.dx + side * 26, outerY)
        ..quadraticBezierTo(center.dx, lidY + 7, center.dx - side * 26, innerY)
        ..close();
      canvas.drawPath(
          lid,
          _linear(Rect.fromLTWH(center.dx - 26, center.dy - 26, 52, 52),
              const [furLight, fur]));
      final edge = Path()
        ..moveTo(center.dx - side * 23, innerY)
        ..quadraticBezierTo(center.dx, lidY + 7, center.dx + side * 23, outerY);
      canvas.drawPath(edge, _stroke(ink, 4.2));
    }
    // Dizzy spiral fades in over the eye.
    if (pose.dizzy > 0.02) {
      canvas.drawRect(eyeRect,
          _fill(Colors.white.withValues(alpha: _c01(pose.dizzy) * 0.65)));
      final spiral = Path();
      for (var i = 0; i <= 44; i++) {
        final t = i / 44;
        final a = t * math.pi * 5.2;
        final r = 2 + t * 14;
        final p = Offset(
            center.dx + math.cos(a) * r, center.dy + math.sin(a) * r * 0.92);
        if (i == 0) {
          spiral.moveTo(p.dx, p.dy);
        } else {
          spiral.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
          spiral,
          _stroke(const Color(0xFF5B3A8E).withValues(alpha: _c01(pose.dizzy)),
              3.4));
    }
    canvas.restore();

    // Thick upper lash line following the almond top, tapering flick out.
    final lash = Path()
      ..moveTo(center.dx - side * 23, center.dy + 2)
      ..cubicTo(center.dx - side * 10, center.dy - 20 * hScale,
          center.dx + side * 11, center.dy - 19 * hScale,
          center.dx + side * 23, center.dy - 1);
    canvas.drawPath(lash, _stroke(ink, 4.6));
    canvas.drawLine(center + Offset(side * 22, -1),
        center + Offset(side * 27, -5), _stroke(ink, 3.2));
    // Fine lower lid line.
    final lower = Path()
      ..moveTo(center.dx - side * 20, center.dy + 5)
      ..cubicTo(center.dx - side * 8, center.dy + 15 * hScale,
          center.dx + side * 10, center.dy + 14 * hScale,
          center.dx + side * 21, center.dy + 2);
    canvas.drawPath(
        lower, _stroke(const Color(0xFF8A5A2B).withValues(alpha: 0.65), 2));
    // Eyelid skin fold above the eye.
    final fold = Path()
      ..moveTo(center.dx - side * 19, center.dy - 16 * hScale)
      ..quadraticBezierTo(center.dx, center.dy - 25 * hScale,
          center.dx + side * 19, center.dy - 15 * hScale);
    canvas.drawPath(fold, _stroke(furDark.withValues(alpha: 0.5), 2.2));
    // Pink tear duct at the inner corner.
    canvas.drawCircle(center + Offset(-side * 21.5, 2.5), 2.6,
        _fill(deepPink.withValues(alpha: 0.85)));
  }

  void _brows(Canvas canvas, double angryAmt) {
    final expr = pose.expression;
    for (final side in [-1.0, 1.0]) {
      var innerY = 88.0;
      var outerY = 84.0;
      if (angryAmt > 0) {
        innerY += 13 * angryAmt;
        outerY -= 5 * angryAmt;
      }
      if (expr == 2) {
        innerY -= 9; // sad / pleading
        outerY += 5;
      }
      if (expr == 7) {
        innerY -= 10; // surprised, raised
        outerY -= 10;
      }
      if (expr == 4 || pose.sleeping) {
        innerY += 5;
        outerY += 5;
      }
      if (expr == 8) {
        innerY += 4; // sour wince
        outerY -= 3;
      }
      final inner = Offset(150 + side * 20, innerY);
      final outer = Offset(150 + side * 58, outerY);
      // Soft brow ridge, then fanned fur strokes along it.
      final ridge = Path()
        ..moveTo(outer.dx, outer.dy)
        ..quadraticBezierTo(
            150 + side * 39, math.min(innerY, outerY) - 7, inner.dx, inner.dy);
      canvas.drawPath(
          ridge, _softStroke(stripe.withValues(alpha: 0.4), 7, 2.5));
      final hair = _stroke(const Color(0xFF8A4B1F).withValues(alpha: 0.75), 2.4);
      for (var i = 0; i < 7; i++) {
        final t = i / 6;
        final bx = outer.dx + (inner.dx - outer.dx) * t;
        final by = outer.dy + (inner.dy - outer.dy) * t -
            math.sin(t * math.pi) * 5;
        canvas.drawLine(Offset(bx, by + 2),
            Offset(bx - side * 3, by - 5), hair);
      }
    }
  }

  void _nose(Canvas canvas) {
    // Sneeze scrunch lines over the nose bridge.
    if (pose.expression == 6) {
      final scrunch = _stroke(ink.withValues(alpha: 0.6), 3.2);
      canvas.drawLine(const Offset(137, 132), const Offset(146, 139), scrunch);
      canvas.drawLine(const Offset(163, 132), const Offset(154, 139), scrunch);
    }
    // Rounded-triangle nose with gradient, nostrils and a highlight.
    final nose = Path()
      ..moveTo(136, 145)
      ..quadraticBezierTo(150, 138, 164, 145)
      ..quadraticBezierTo(162, 157, 150, 160)
      ..quadraticBezierTo(138, 157, 136, 145)
      ..close();
    canvas.drawPath(
        nose,
        _radial(const Rect.fromLTWH(135, 137, 30, 25),
            const [Color(0xFFFFB9C8), deepPink, Color(0xFFD94F72)],
            stops: const [0.0, 0.55, 1.0]));
    canvas.drawPath(nose, _stroke(const Color(0xFFB83A5C).withValues(alpha: 0.6), 1.8));
    for (final dx in [-6.5, 6.5]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(150 + dx, 151), width: 5.5, height: 3.6),
        _fill(const Color(0xFF9E2B4A).withValues(alpha: 0.8)),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(144, 144), width: 8, height: 4.5),
      _fill(Colors.white.withValues(alpha: 0.85)),
    );
    // Philtrum line down to the mouth.
    canvas.drawLine(const Offset(150, 160), const Offset(150, 167),
        _stroke(const Color(0xFFB83A5C).withValues(alpha: 0.7), 2.4));
  }

  void _whiskers(Canvas canvas) {
    final droop = pose.expression == 4 || pose.sleeping ? 8.0 : 0.0;
    final shadow = _stroke(furDark.withValues(alpha: 0.35), 2.6);
    for (final side in [-1.0, 1.0]) {
      // Six long whiskers fanning from the muzzle pad, drooping at tips.
      for (var i = 0; i < 6; i++) {
        final start = Offset(150 + side * (30 + (i % 2) * 6), 150.0 + i * 5.5);
        final end = Offset(
            150 + side * (118 - (i - 2.5).abs() * 7),
            132.0 + i * 11 + droop);
        final mid = Offset(150 + side * 78, (start.dy + end.dy) / 2 - 6);
        final line = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
        canvas.drawPath(line.shift(const Offset(0, 1.6)), shadow);
        // Tapered look: thick base pass, fine full-length pass.
        canvas.drawPath(
            line, _stroke(Colors.white.withValues(alpha: 0.55), 2.4));
        canvas.drawPath(
            line, _stroke(Colors.white.withValues(alpha: 0.9), 1.2));
        // Follicle dot where the whisker leaves the muzzle.
        canvas.drawCircle(start, 1.6,
            _fill(furDark.withValues(alpha: 0.45)));
      }
      // Two eyebrow whiskers sweeping up.
      for (var i = 0; i < 2; i++) {
        final start = Offset(150 + side * (34 + i * 12), 92.0 - i * 3);
        final end = Offset(150 + side * (86 + i * 14), 58.0 + i * 10 + droop);
        final mid = Offset(150 + side * 62, 66.0 + i * 6);
        final line = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
        canvas.drawPath(line.shift(const Offset(0, 1.4)), shadow);
        canvas.drawPath(
            line, _stroke(Colors.white.withValues(alpha: 0.8), 1.5));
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
      case 1: // laugh: wide open D with fangs and tongue
        final mouth = Path()
          ..moveTo(120, 166)
          ..quadraticBezierTo(150, 158, 180, 166)
          ..quadraticBezierTo(178, 198, 150, 202)
          ..quadraticBezierTo(122, 198, 120, 166)
          ..close();
        _openMouth(canvas, mouth, const Rect.fromLTWH(118, 156, 64, 48),
            fangs: true);
      case 2: // cry: wobbly frown
        final frown = Path()..moveTo(132, 184);
        for (var i = 0; i < 4; i++) {
          frown.quadraticBezierTo(
              137.0 + i * 9, 176 + (i.isOdd ? 3 : 0), 141.0 + i * 9, 183);
        }
        canvas.drawPath(frown, _stroke(ink, 4.2));
      case 3: // angry: gritted teeth with fangs bared
        final teethRect = RRect.fromRectAndRadius(
            const Rect.fromLTWH(128, 168, 44, 17), const Radius.circular(8));
        canvas.drawRRect(teethRect, _fill(Colors.white));
        canvas.save();
        canvas.clipRRect(teethRect);
        final grid = _stroke(ink.withValues(alpha: 0.55), 2);
        for (var x = 136.0; x < 170; x += 8) {
          canvas.drawLine(Offset(x, 168), Offset(x, 185), grid);
        }
        canvas.drawLine(const Offset(128, 176.5), const Offset(172, 176.5), grid);
        canvas.restore();
        canvas.drawRRect(teethRect, _stroke(ink, 3.2));
        for (final side in [-1.0, 1.0]) {
          final fang = Path()
            ..moveTo(150 + side * 17, 184)
            ..lineTo(150 + side * 11, 184)
            ..lineTo(150 + side * 14, 195)
            ..close();
          canvas.drawPath(fang, _fill(Colors.white));
          canvas.drawPath(fang, _stroke(ink.withValues(alpha: 0.5), 1.8));
        }
      case 4: // sleepy: tiny flat omega mouth
        _omegaMouth(canvas, 0.55);
      case 5: // yawn: big oval, tongue curled, fangs showing
        final mouth = Path()
          ..addOval(Rect.fromCenter(
              center: const Offset(150, 184), width: 44, height: 54));
        _openMouth(canvas, mouth, const Rect.fromLTWH(127, 156, 46, 56),
            fangs: true);
      case 6: // sneeze: small open mouth + motion lines
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 176), width: 26, height: 19),
          _fill(const Color(0xFF8E2F3C)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 181), width: 15, height: 8),
          _fill(const Color(0xFFFF8FA3)),
        );
        final lines = _stroke(const Color(0xFF7FB6D9), 4);
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(Offset(150 + side * 58, 166),
              Offset(150 + side * 82, 158), lines);
          canvas.drawLine(Offset(150 + side * 60, 186),
              Offset(150 + side * 86, 190), lines);
        }
      case 7: // surprised O
        canvas.drawCircle(const Offset(150, 178), 11.5,
            _fill(const Color(0xFF8E2F3C)));
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 183), width: 13, height: 8),
          _fill(const Color(0xFFFF8FA3)),
        );
        canvas.drawCircle(const Offset(150, 178), 11.5,
            _stroke(ink.withValues(alpha: 0.5), 2.6));
      case 8: // sour pucker
        _pucker(canvas, math.max(0.75, _c01(pose.sour)));
      case 9: // spicy: tongue out, flame
        _spicyMouth(canvas, math.max(0.8, _c01(pose.spicy)));
      case 10: // singing: open oval that follows mouthOpen + notes
        final h = 20 + open * 30;
        final mouth = Path()
          ..addOval(Rect.fromCenter(
              center: Offset(150, 167 + h / 2), width: 35, height: h));
        _openMouth(canvas, mouth, Rect.fromLTWH(132, 165, 36, h + 4));
        _musicNote(canvas, const Offset(240, 100), 1, const Color(0xFF8B5CF6));
        _musicNote(canvas, const Offset(58, 84), 0.72,
            const Color(0xFFFF6B9D).withValues(alpha: 0.8));
      default: // 0 normal: closed omega smile, or talking open mouth
        if (open > 0.08) {
          final h = 11 + open * 32;
          final w = 30 + open * 12;
          final mouth = Path()
            ..moveTo(150 - w / 2, 167)
            ..quadraticBezierTo(150, 162, 150 + w / 2, 167)
            ..quadraticBezierTo(150 + w / 2 - 2, 167 + h, 150, 167 + h)
            ..quadraticBezierTo(150 - w / 2 + 2, 167 + h, 150 - w / 2, 167)
            ..close();
          _openMouth(canvas, mouth, Rect.fromLTWH(150 - w / 2, 162, w, h + 4),
              fangs: open > 0.55);
        } else {
          _omegaMouth(canvas, 1);
        }
    }
  }

  /// Closed cat mouth: the classic omega (ω) shape under the philtrum.
  void _omegaMouth(Canvas canvas, double scale) {
    final p = _stroke(ink, 3.6);
    for (final side in [-1.0, 1.0]) {
      final arc = Path()
        ..moveTo(150, 167)
        ..cubicTo(150 + side * 3 * scale, 174 * scale + 167 * (1 - scale),
            150 + side * 13 * scale, 176, 150 + side * 19 * scale, 169);
      canvas.drawPath(arc, p);
    }
  }

  /// Fills an open-mouth [path]: dark interior, upper teeth, optional
  /// tiny fangs, pink tongue with a centre groove.
  void _openMouth(Canvas canvas, Path path, Rect bounds,
      {bool fangs = false}) {
    canvas.drawPath(
      path,
      _radial(bounds, const [Color(0xFFA83A4A), Color(0xFF6E1F2E)],
          center: const Alignment(0, -0.5)),
    );
    canvas.save();
    canvas.clipPath(path);
    // Upper teeth band.
    canvas.drawRect(
      Rect.fromLTWH(bounds.left, bounds.top, bounds.width, bounds.height * 0.2),
      _fill(Colors.white),
    );
    if (fangs) {
      for (final side in [-1.0, 1.0]) {
        final fang = Path()
          ..moveTo(bounds.center.dx + side * bounds.width * 0.3,
              bounds.top + bounds.height * 0.16)
          ..lineTo(bounds.center.dx + side * bounds.width * 0.17,
              bounds.top + bounds.height * 0.16)
          ..lineTo(bounds.center.dx + side * bounds.width * 0.24,
              bounds.top + bounds.height * 0.42)
          ..close();
        canvas.drawPath(fang, _fill(Colors.white));
      }
    }
    // Tongue.
    final tongueRect = Rect.fromCenter(
        center: Offset(bounds.center.dx, bounds.bottom - bounds.height * 0.15),
        width: bounds.width * 0.62,
        height: bounds.height * 0.44);
    canvas.drawOval(
      tongueRect,
      _radial(tongueRect,
          const [Color(0xFFFFB3C2), Color(0xFFF2708C)]),
    );
    canvas.drawLine(
      Offset(bounds.center.dx, tongueRect.top + 4),
      Offset(bounds.center.dx, tongueRect.bottom - 3),
      _stroke(const Color(0xFFD6456B).withValues(alpha: 0.6), 2.4),
    );
    // Inner shadow at the mouth corners.
    canvas.drawOval(
        Rect.fromLTWH(bounds.left - 6, bounds.top, 20, bounds.height),
        _softFill(Colors.black.withValues(alpha: 0.25), 5));
    canvas.drawOval(
        Rect.fromLTWH(bounds.right - 14, bounds.top, 20, bounds.height),
        _softFill(Colors.black.withValues(alpha: 0.25), 5));
    canvas.restore();
    canvas.drawPath(path, _stroke(ink.withValues(alpha: 0.55), 2.8));
  }

  void _pucker(Canvas canvas, double amount) {
    final w = 12 + amount * 7;
    final lips = _stroke(const Color(0xFFC24A63), 4.6);
    canvas.drawArc(
        Rect.fromCenter(center: Offset(150 - w / 2, 170), width: w, height: 15),
        math.pi + 0.3, math.pi - 0.6, false, lips);
    canvas.drawArc(
        Rect.fromCenter(center: Offset(150 + w / 2, 170), width: w, height: 15),
        math.pi + 0.3, math.pi - 0.6, false, lips);
    canvas.drawArc(
        Rect.fromCenter(center: const Offset(150, 176), width: w * 1.5, height: 13),
        0.35, math.pi - 0.7, false, lips);
    canvas.drawCircle(const Offset(150, 172), 3, _fill(const Color(0xFF8E2F3C)));
    // Sucked-in cheek lines.
    final cheek = _stroke(furDark.withValues(alpha: 0.55), 3.2);
    for (final side in [-1.0, 1.0]) {
      canvas.drawArc(
        Rect.fromLTWH(side < 0 ? 88 : 182, 160, 30, 26),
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
    // Long tongue lolling out, panting.
    canvas.save();
    canvas.translate(150, 184);
    canvas.rotate(0.16);
    const tongue = Rect.fromLTWH(-10, 0, 20, 36);
    canvas.drawRRect(
        RRect.fromRectAndRadius(tongue, const Radius.circular(10)),
        _linear(tongue, const [Color(0xFFFF8FA3), Color(0xFFF0567E)]));
    canvas.drawLine(const Offset(0, 6), const Offset(0, 28),
        _stroke(const Color(0xFFD6456B), 3));
    canvas.drawOval(const Rect.fromLTWH(-7, 2, 6, 24),
        _softFill(Colors.white.withValues(alpha: 0.35), 3));
    canvas.restore();
    if (amount > 0.5) {
      final s = 26 + amount * 22;
      canvas.drawPath(_flame(const Offset(188, 184), s, 7),
          _fill(const Color(0xFFF97316).withValues(alpha: 0.92)));
      canvas.drawPath(_flame(const Offset(188, 184), s * 0.62, 5),
          _fill(const Color(0xFFFBBF24)));
      canvas.drawPath(_flame(const Offset(188, 184), s * 0.34, 3),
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
    final amount =
        math.max(_c01(pose.tears), pose.expression == 2 ? 0.85 : 0.0);
    if (amount <= 0.02) return;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final t = (amount * 1.4 - i * 0.34).clamp(0.0, 1.0);
        if (t <= 0) continue;
        final at = Offset(150 + side * (46 + i * 7), 142.0 + i * 34);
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
      final at = Offset(150 + math.cos(a) * 90, 52 + math.sin(a) * 26);
      final star = _star(at, 12, a);
      canvas.drawPath(
          star, _fill(const Color(0xFFFFC93C).withValues(alpha: amount)));
      canvas.drawPath(
          star, _stroke(const Color(0xFFF07F13).withValues(alpha: amount), 2.2));
    }
  }

  // ---- soap foam bubble clusters for bath time
  void _foam(Canvas canvas) {
    const bubbles = <Offset>[
      Offset(104, 62), Offset(140, 46), Offset(178, 50), Offset(206, 74),
      Offset(78, 106), Offset(226, 112), Offset(120, 70), Offset(166, 66),
      Offset(96, 220), Offset(204, 224), Offset(150, 238), Offset(86, 280),
      Offset(214, 284), Offset(150, 314), Offset(112, 332), Offset(190, 334),
      Offset(128, 54), Offset(192, 60), Offset(88, 150), Offset(214, 152),
    ];
    final count = (bubbles.length * _c01(pose.foam)).round();
    for (var i = 0; i < count; i++) {
      final r = 12.0 + (i % 4) * 3.5;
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
      canvas.drawArc(rect.deflate(2.5), 2.4, 1.1, false,
          _stroke(Colors.white.withValues(alpha: 0.7), 2));
    }
  }

  // ---- floating Zzz while sleeping
  void _sleepZs(Canvas canvas) {
    const spots = [Offset(224, 80), Offset(244, 54), Offset(268, 26)];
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
    canvas.translate(194, 218);
    canvas.rotate(0.07);
    const tail = Rect.fromLTWH(-15, 0, 30, 62);
    canvas.drawRRect(
        RRect.fromRectAndRadius(tail, const Radius.circular(9)),
        _linear(tail, [Color.lerp(color, Colors.white, 0.25) ?? color, dark]));
    for (final y in [15.0, 33.0]) {
      canvas.drawRect(Rect.fromLTWH(-15, y, 30, 8),
          _fill(Colors.white.withValues(alpha: 0.4)));
    }
    // Knit shading.
    canvas.drawOval(const Rect.fromLTWH(2, 0, 14, 62),
        _softFill(Colors.black.withValues(alpha: 0.14), 4));
    final fringe = _stroke(dark, 3.4);
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(Offset(i * 6.5, 60), Offset(i * 6.5, 72), fringe);
    }
    canvas.restore();
    // Neck band over the ruff.
    const bandRect = Rect.fromLTWH(92, 194, 116, 30);
    final band = RRect.fromRectAndRadius(bandRect, const Radius.circular(15));
    canvas.drawRRect(
        band,
        _linear(bandRect,
            [Color.lerp(color, Colors.white, 0.3) ?? color, dark]));
    canvas.save();
    canvas.clipRRect(band);
    for (var x = 106.0; x < 202; x += 24) {
      canvas.drawRect(Rect.fromLTWH(x, 192, 10, 34),
          _fill(Colors.white.withValues(alpha: 0.35)));
    }
    canvas.drawOval(const Rect.fromLTWH(96, 216, 108, 16),
        _softFill(Colors.black.withValues(alpha: 0.16), 5));
    canvas.restore();
    canvas.drawCircle(const Offset(196, 210), 12.5, _fill(dark));
    canvas.drawCircle(const Offset(192, 205), 4,
        _fill(Colors.white.withValues(alpha: 0.5)));
  }

  // ---- outfit: glasses, six styles
  void _glasses(Canvas canvas, int kind) {
    const left = Offset(112, 118);
    const right = Offset(188, 118);
    void temples(Paint p) {
      canvas.drawLine(const Offset(85, 110), const Offset(56, 100), p);
      canvas.drawLine(const Offset(215, 110), const Offset(244, 100), p);
    }

    switch (kind) {
      case 0: // classic round
        final p = _stroke(const Color(0xFF333333), 5.6);
        canvas.drawCircle(left, 27, p);
        canvas.drawCircle(right, 27, p);
        canvas.drawCircle(left, 27,
            _fill(const Color(0xFFDFF3FF).withValues(alpha: 0.14)));
        canvas.drawCircle(right, 27,
            _fill(const Color(0xFFDFF3FF).withValues(alpha: 0.14)));
        canvas.drawLine(const Offset(139, 112), const Offset(161, 112), p);
        temples(p);
      case 1: // gold stars
        final p = _stroke(const Color(0xFFF0A81E), 5.2);
        for (final c in [left, right]) {
          final star = _star(c, 34, 0);
          canvas.drawPath(
              star, _fill(const Color(0xFFFFE9A8).withValues(alpha: 0.3)));
          canvas.drawPath(star, p);
        }
        canvas.drawLine(const Offset(142, 112), const Offset(158, 112), p);
        temples(p);
      case 2: // pink hearts
        final p = _stroke(const Color(0xFFFF5E8A), 5.2);
        for (final c in [left, right]) {
          final heart = _heart(c + const Offset(0, 2), 28);
          canvas.drawPath(
              heart, _fill(const Color(0xFFFFC2D4).withValues(alpha: 0.35)));
          canvas.drawPath(heart, p);
        }
        canvas.drawLine(const Offset(142, 108), const Offset(158, 108), p);
        temples(p);
      case 3: // cool shades
        for (final c in [left, right]) {
          final lens = Path()
            ..moveTo(c.dx - 30, c.dy - 15)
            ..lineTo(c.dx + 30, c.dy - 15)
            ..quadraticBezierTo(c.dx + 28, c.dy + 22, c.dx, c.dy + 25)
            ..quadraticBezierTo(c.dx - 28, c.dy + 22, c.dx - 30, c.dy - 15)
            ..close();
          canvas.drawPath(
              lens,
              _linear(Rect.fromCenter(center: c, width: 60, height: 42),
                  const [Color(0xFF3A4A63), Color(0xFF10151F)]));
          canvas.save();
          canvas.clipPath(lens);
          final shine = Path()
            ..moveTo(c.dx - 17, c.dy + 24)
            ..lineTo(c.dx + 5, c.dy - 17)
            ..lineTo(c.dx + 17, c.dy - 17)
            ..lineTo(c.dx - 5, c.dy + 24)
            ..close();
          canvas.drawPath(
              shine, _fill(Colors.white.withValues(alpha: 0.32)));
          canvas.restore();
          canvas.drawPath(lens, _stroke(Colors.black, 4));
        }
        canvas.drawLine(const Offset(140, 106), const Offset(160, 106),
            _stroke(Colors.black, 7));
        temples(_stroke(Colors.black, 6));
      case 4: // gold monocle with a dotted chain
        final p = _stroke(const Color(0xFFD9A441), 5.2);
        canvas.drawCircle(right, 28, p);
        canvas.drawCircle(right, 28,
            _fill(const Color(0xFFDFF3FF).withValues(alpha: 0.22)));
        for (var i = 0; i <= 7; i++) {
          final t = i / 7;
          final at = Offset(214 + math.sin(t * math.pi) * 13, 138 + t * 64);
          canvas.drawCircle(at, 2.8, _fill(const Color(0xFFD9A441)));
        }
        canvas.drawPath(_star(const Offset(216, 210), 8, 0.4),
            _fill(const Color(0xFFFFC93C)));
      default: // rainbow rings
        const rings = [
          Color(0xFFE84A4A),
          Color(0xFFFFB020),
          Color(0xFF3E8FE0),
        ];
        for (final c in [left, right]) {
          for (var i = 0; i < rings.length; i++) {
            canvas.drawCircle(c, 28.0 - i * 5, _stroke(rings[i], 4.4));
          }
        }
        canvas.drawLine(const Offset(139, 112), const Offset(161, 112),
            _stroke(const Color(0xFF8B5CF6), 6));
        temples(_stroke(const Color(0xFF8B5CF6), 5.2));
    }
  }

  // ---- outfit: hair bow on the right ear, six colours
  void _bow(Canvas canvas, Color color) {
    final dark = Color.lerp(color, Colors.black, 0.2) ?? color;
    canvas.save();
    canvas.translate(216, 48);
    canvas.rotate(0.32);
    for (final side in [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(0, 0)
        ..cubicTo(side * 15, -19, side * 38, -17, side * 40, -2)
        ..cubicTo(side * 38, 13, side * 14, 16, 0, 4)
        ..close();
      canvas.drawPath(
          loop,
          _radial(Rect.fromLTWH(side < 0 ? -42 : 0, -21, 42, 40),
              [Color.lerp(color, Colors.white, 0.35) ?? color, color, dark],
              stops: const [0.0, 0.6, 1.0]));
      canvas.drawPath(loop, _stroke(dark.withValues(alpha: 0.55), 2.4));
      // Fabric crease from the knot.
      canvas.drawLine(Offset(side * 4, 1), Offset(side * 26, -4),
          _stroke(dark.withValues(alpha: 0.5), 2.2));
      canvas.drawCircle(Offset(side * 25, -6), 3.8,
          _fill(Colors.white.withValues(alpha: 0.75)));
      canvas.drawCircle(Offset(side * 15, 6), 2.8,
          _fill(Colors.white.withValues(alpha: 0.6)));
      // Ribbon tail.
      final tail = Path()
        ..moveTo(side * 4, 8)
        ..lineTo(side * 17, 29)
        ..lineTo(side * 8, 27)
        ..lineTo(side * 2, 35)
        ..lineTo(side * -2, 12)
        ..close();
      canvas.drawPath(tail, _fill(dark));
    }
    canvas.drawCircle(Offset.zero, 9.5, _fill(dark));
    canvas.drawCircle(const Offset(-3, -3), 3.4,
        _fill(Colors.white.withValues(alpha: 0.7)));
    canvas.restore();
  }

  // ---- outfit: hats, six styles (sized to the narrower realistic head)
  void _hat(Canvas canvas, int kind) {
    switch (kind) {
      case 0: // teal baseball cap
        const dome = Rect.fromLTWH(96, 12, 108, 88);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFF4FD1C5), Color(0xFF159E93)]));
        final seams =
            _stroke(const Color(0xFF0F7A72).withValues(alpha: 0.7), 3);
        canvas.drawArc(const Rect.fromLTWH(120, 14, 60, 84), math.pi, math.pi,
            false, seams);
        canvas.drawCircle(const Offset(150, 15), 6.5,
            _fill(const Color(0xFFFFC93C)));
        final brim = Rect.fromCenter(
            center: const Offset(196, 58), width: 84, height: 20);
        canvas.drawOval(
            brim, _linear(brim, const [Color(0xFF1FB3A6), Color(0xFF0F7A72)]));
        canvas.drawPath(_star(const Offset(150, 42), 10.5, 0),
            _fill(Colors.white.withValues(alpha: 0.9)));
      case 1: // striped party cone with pompom
        final cone = Path()
          ..moveTo(116, 70)
          ..lineTo(150, -20)
          ..lineTo(184, 70)
          ..close();
        canvas.drawPath(
            cone,
            _linear(const Rect.fromLTWH(114, -22, 72, 94),
                const [Color(0xFFB388FF), Color(0xFF7C4DFF)]));
        canvas.save();
        canvas.clipPath(cone);
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(Rect.fromLTWH(108, 12.0 + i * 24, 84, 11),
              _fill(const Color(0xFFFF8FB3).withValues(alpha: 0.85)));
        }
        canvas.drawOval(const Rect.fromLTWH(150, -22, 38, 96),
            _softFill(Colors.black.withValues(alpha: 0.14), 6));
        canvas.restore();
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 71), width: 78, height: 16),
          _fill(const Color(0xFFFF6B9D)),
        );
        canvas.drawCircle(const Offset(150, -24), 12.5,
            _radial(const Rect.fromLTWH(137, -37, 26, 26),
                const [Color(0xFFFFE082), Color(0xFFFFB020)]));
      case 2: // gold crown with gems
        final crown = Path()
          ..moveTo(106, 74)
          ..lineTo(104, 28)
          ..lineTo(128, 49)
          ..lineTo(150, 18)
          ..lineTo(172, 49)
          ..lineTo(196, 28)
          ..lineTo(194, 74)
          ..close();
        canvas.drawPath(
            crown,
            _linear(const Rect.fromLTWH(102, 16, 96, 60),
                const [Color(0xFFFFE082), Color(0xFFF5B921), Color(0xFFD9940D)]));
        canvas.drawPath(crown,
            _stroke(const Color(0xFFB97A08).withValues(alpha: 0.7), 2.5));
        for (final at in [
          const Offset(104, 24),
          const Offset(150, 14),
          const Offset(196, 24)
        ]) {
          canvas.drawCircle(at, 6.5, _fill(const Color(0xFFFFC93C)));
          canvas.drawCircle(at + const Offset(-2, -2), 2,
              _fill(Colors.white.withValues(alpha: 0.8)));
        }
        const gems = [Color(0xFFE84A4A), Color(0xFF35C4D8), Color(0xFF9B6BF3)];
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
              _heart(Offset(124.0 + i * 26, 62), 7.5), _fill(gems[i]));
        }
      case 3: // straw sun hat with a flower
        final brim = Rect.fromCenter(
            center: const Offset(150, 66), width: 168, height: 33);
        canvas.drawOval(
            brim, _linear(brim, const [Color(0xFFFFE9A8), Color(0xFFF2C94C)]));
        // Woven rings on the brim.
        for (var i = 1; i <= 3; i++) {
          canvas.drawOval(brim.deflate(i * 7.0),
              _stroke(const Color(0xFFD9A441).withValues(alpha: 0.4), 1.8));
        }
        const dome = Rect.fromLTWH(104, 10, 92, 80);
        canvas.drawArc(
            dome,
            math.pi,
            math.pi,
            true,
            _radial(dome, const [Color(0xFFFFF3C4), Color(0xFFF2C94C)]));
        canvas.drawRect(const Rect.fromLTWH(106, 50, 88, 13),
            _fill(const Color(0xFFFF6B9D)));
        for (var i = 0; i < 5; i++) {
          final a = i * math.pi * 2 / 5;
          canvas.drawCircle(
              Offset(200 + math.cos(a) * 11.5, 44 + math.sin(a) * 11.5), 8.5,
              _fill(const Color(0xFFFF8FB3)));
        }
        canvas.drawCircle(const Offset(200, 44), 7,
            _fill(const Color(0xFFFFC93C)));
      case 4: // ribbed beanie with pompom
        const dome = Rect.fromLTWH(94, 8, 112, 92);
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
        for (var x = 110.0; x < 194; x += 14) {
          canvas.drawLine(Offset(x, 6), Offset(x, 58), ribs);
        }
        canvas.drawOval(const Rect.fromLTWH(160, 8, 48, 60),
            _softFill(Colors.black.withValues(alpha: 0.13), 7));
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(90, 47, 120, 23), const Radius.circular(11)),
          _linear(const Rect.fromLTWH(90, 47, 120, 23),
              const [Color(0xFF5EA9EC), Color(0xFF2B6CB8)]),
        );
        for (final at in [
          const Offset(138, 0),
          const Offset(152, -6),
          const Offset(164, 2),
          const Offset(150, 6),
        ]) {
          canvas.drawCircle(at, 10.5, _fill(Colors.white));
        }
        canvas.drawCircle(const Offset(146, -2), 4,
            _fill(const Color(0xFFDFF3FF)));
      default: // pirate-ish bandana with a paw emblem
        const dome = Rect.fromLTWH(92, 10, 116, 90);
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
                Offset(106.0 + col * 23 + (row.isOdd ? 11 : 0),
                    22.0 + row * 15),
                3.3,
                _fill(Colors.white.withValues(alpha: 0.65)));
          }
        }
        canvas.drawOval(const Rect.fromLTWH(162, 10, 48, 58),
            _softFill(Colors.black.withValues(alpha: 0.14), 7));
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(92, 49, 116, 16), const Radius.circular(8)),
          _fill(const Color(0xFFB92A1E)),
        );
        // Knot and tails at the side.
        canvas.drawCircle(const Offset(210, 57), 9.5,
            _fill(const Color(0xFFD93A2B)));
        final tails = Path()
          ..moveTo(214, 63)
          ..lineTo(231, 98)
          ..lineTo(218, 94)
          ..lineTo(210, 104)
          ..lineTo(204, 67)
          ..close();
        canvas.drawPath(tails, _fill(const Color(0xFFC23327)));
        // White paw emblem.
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(150, 37), width: 20, height: 15),
          _fill(Colors.white),
        );
        for (var i = -1; i <= 1; i++) {
          canvas.drawCircle(Offset(150 + i * 10.5, 24), 4.8, _fill(Colors.white));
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

  static const Color bodyLight = Color(0xFFCDB2FF);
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
      _softFill(
          Colors.black.withValues(alpha: math.max(0.06, 0.18 - hop * 0.002)),
          5),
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

  Paint _bodyPaint(Rect rect) => _radial(
      rect, const [bodyLight, body, bodyDark],
      stops: const [0.0, 0.55, 1.0]);

  void _feet(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      final rect = Rect.fromCenter(
          center: Offset(80 + side * 27, 164), width: 40, height: 19);
      canvas.drawOval(rect, _bodyPaint(rect));
      canvas.drawOval(rect, _stroke(bodyDark.withValues(alpha: 0.4), 2));
      for (var i = -1; i <= 1; i++) {
        canvas.drawCircle(Offset(80 + side * 27 + i * 10, 160), 3.4,
            _fill(const Color(0xFFFFC2D4)));
      }
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(80 + side * 27 - 6, 159), width: 16, height: 6),
        _softFill(Colors.white.withValues(alpha: 0.4), 3),
      );
    }
  }

  void _arm(Canvas canvas, double side, double wave) {
    final rest = side * 0.85;
    final raised = -side * 2.5;
    canvas.save();
    canvas.translate(80 + side * 47, 104);
    canvas.rotate(rest + (raised - rest) * wave);
    const rect = Rect.fromLTWH(-8, 0, 16, 34);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        _bodyPaint(rect));
    canvas.drawCircle(const Offset(0, 36), 10,
        _radial(const Rect.fromLTWH(-10, 26, 20, 20),
            const [bodyLight, body, bodyDark],
            stops: const [0.0, 0.55, 1.0]));
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(Offset(i * 6.0, 31), 2.8,
          _fill(const Color(0xFFFFC2D4)));
    }
    canvas.drawCircle(const Offset(-3, 32), 3,
        _fill(Colors.white.withValues(alpha: 0.55)));
    canvas.restore();
  }

  void _body(Canvas canvas) {
    const rect = Rect.fromLTWH(24, 43, 112, 122);
    canvas.drawOval(rect, _bodyPaint(rect));
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    // Spots with soft edges.
    for (final at in [
      const Offset(44, 78),
      const Offset(118, 88),
      const Offset(104, 60),
    ]) {
      canvas.drawCircle(
          at, 7.5, _softFill(bodyDark.withValues(alpha: 0.35), 3));
    }
    // Cream belly patch with a tiny star.
    const bellyRect = Rect.fromLTWH(49, 99, 62, 58);
    canvas.drawOval(
        bellyRect, _radial(bellyRect, const [Colors.white, belly]));
    canvas.drawPath(_star(const Offset(80, 128), 11, 0.2),
        _fill(const Color(0xFFFFC93C)));
    // Glossy sheen + lower-body AO + rim light on the right.
    canvas.drawOval(const Rect.fromLTWH(40, 50, 46, 32),
        _softFill(Colors.white.withValues(alpha: 0.38), 7));
    canvas.drawOval(const Rect.fromLTWH(38, 138, 84, 34),
        _softFill(bodyDark.withValues(alpha: 0.35), 8));
    final rim = Path()
      ..moveTo(112, 58)
      ..cubicTo(130, 78, 134, 106, 124, 132);
    canvas.drawPath(rim,
        _softStroke(const Color(0xFFE9DCFF).withValues(alpha: 0.65), 3.4, 2.5));
    canvas.restore();
    canvas.drawOval(rect, _stroke(bodyDark.withValues(alpha: 0.4), 2.2));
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
      canvas.drawPath(
          horn, _stroke(const Color(0xFFC47F0E).withValues(alpha: 0.55), 2));
    }
    // Antenna with a star on top.
    final stalk = Path()
      ..moveTo(80, 46)
      ..quadraticBezierTo(86, 28, 96, 20);
    canvas.drawPath(stalk, _stroke(bodyDark, 4.5));
    final star = _star(const Offset(100, 15), 13, 0.3);
    canvas.drawPath(
        star,
        _radial(const Rect.fromLTWH(87, 2, 26, 26),
            const [Color(0xFFFFE082), Color(0xFFFFB020)]));
    canvas.drawPath(star, _stroke(const Color(0xFFF07F13), 2.2));
    canvas.drawCircle(const Offset(96, 10), 2.6,
        _fill(Colors.white.withValues(alpha: 0.85)));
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
        _softFill(const Color(0xFFFF9FB2).withValues(alpha: 0.55), 4),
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
    canvas.drawPath(
        grin,
        _radial(const Rect.fromLTWH(54, 108, 54, 40),
            const [Color(0xFF8E2F3C), Color(0xFF5E1B28)]));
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
      _radial(const Rect.fromLTWH(68, 112, 28, 22),
          const [Color(0xFFFFB3C2), Color(0xFFFF8FA3)]),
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
    canvas.drawOval(
        rect,
        _radial(rect, const [Colors.white, Color(0xFFEDE4FF)],
            center: const Alignment(0, -0.4)));
    final iris = Offset(center.dx + look, center.dy + 1);
    final irisRect =
        Rect.fromCenter(center: iris, width: r * 1.05, height: r * 1.2);
    canvas.drawOval(
      irisRect,
      _radial(
        irisRect,
        const [Color(0xFF9FF0DE), Color(0xFF14B8A6), Color(0xFF0B6E63)],
        center: const Alignment(-0.25, -0.45),
        stops: const [0.0, 0.55, 1.0],
      ),
    );
    // Iris striations + limbal ring.
    for (var i = 0; i < 18; i++) {
      final a = i * math.pi * 2 / 18;
      canvas.drawLine(
        iris + Offset(math.cos(a) * r * 0.16, math.sin(a) * r * 0.18),
        iris + Offset(math.cos(a) * r * 0.48, math.sin(a) * r * 0.55),
        _stroke(Colors.white.withValues(alpha: 0.22), 1),
      );
    }
    canvas.drawOval(irisRect.deflate(1),
        _stroke(const Color(0xFF07453E).withValues(alpha: 0.7), 2));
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
      canvas.drawPath(
          lid,
          _linear(Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height),
              const [bodyLight, body]));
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
