import 'dart:math';
import 'package:flutter/rendering.dart';
import '../art/drawing.dart' show svgPath;
import '../utils/world.dart';
import 'lifts.dart';
import 'muscles.dart';
import 'shapes.dart';

/// Everything the figure is painted with in one world.
class FigureColors {
  final Color muscle, rest, help, help2, top, low;
  final Color gear, gear2, gear3, metal, metal2, frame, pad, pad2;
  final Color shoe, sole, shadow, hair;

  const FigureColors._({
    required this.muscle,
    required this.rest,
    required this.help,
    required this.help2,
    required this.top,
    required this.low,
    required this.gear,
    required this.gear2,
    required this.gear3,
    required this.metal,
    required this.metal2,
    required this.frame,
    required this.pad,
    required this.pad2,
    required this.shoe,
    required this.sole,
    required this.shadow,
    required this.hair,
  });

  static const _pink = FigureColors._(
    muscle: Color(0xFFCDFF00),
    rest: Color(0xFFA4CF08),
    help: Color(0xFF7E9B14),
    help2: Color(0xFF98BA12),
    top: Color(0xFF6E1A41),
    low: Color(0xFF4C0D2A),
    gear: Color(0xFF4C0D2A),
    gear2: Color(0xFF9B4C67),
    gear3: Color(0xFF7A2B4C),
    metal: Color(0xFFFFFFFF),
    metal2: Color(0xFFF3C9D8),
    frame: Color(0xFFC9668A),
    pad: Color(0xFF4C0D2A),
    pad2: Color(0xFF35071C),
    shoe: Color(0xFFFFFFFF),
    sole: Color(0xFF4C0D2A),
    shadow: Color(0xFFDF83A3),
    hair: Color(0xFF22150F),
  );
  static const _black = FigureColors._(
    muscle: Color(0xFFCDFF00),
    rest: Color(0xFFA4CF08),
    help: Color(0xFF7E9B14),
    help2: Color(0xFF98BA12),
    top: Color(0xFF5A614B),
    low: Color(0xFF3E4433),
    gear: Color(0xFFFF9DBE),
    gear2: Color(0xFFB75F80),
    gear3: Color(0xFF8A3F5C),
    metal: Color(0xFFF7F8EE),
    metal2: Color(0xFFB1B5A3),
    frame: Color(0xFF4A5040),
    pad: Color(0xFFFF9DBE),
    pad2: Color(0xFFB75F80),
    shoe: Color(0xFFF7F8EE),
    sole: Color(0xFFFF9DBE),
    shadow: Color(0xFF1E2118),
    // Dark hair would vanish on near-black.
    hair: Color(0xFF5E3B27),
  );
  static const _cream = FigureColors._(
    muscle: Color(0xFFFF4A1C),
    rest: Color(0xFFE2673C),
    help: Color(0xFFC98A5A),
    help2: Color(0xFFDB8750),
    top: Color(0xFF5B4717),
    low: Color(0xFF33260A),
    gear: Color(0xFF33260A),
    gear2: Color(0xFF8C7640),
    gear3: Color(0xFF66531F),
    metal: Color(0xFFFFFFFF),
    metal2: Color(0xFFD9C48B),
    frame: Color(0xFFC4A963),
    pad: Color(0xFF33260A),
    pad2: Color(0xFF1F1603),
    shoe: Color(0xFFFFFFFF),
    sole: Color(0xFF33260A),
    shadow: Color(0xFFE6CD90),
    hair: Color(0xFF22150F),
  );

  static FigureColors of(World world) => world.isDark
      ? _black
      : world == World.calm
      ? _cream
      : _pink;

  Color get skin => const Color(0xFFCF9468);
  Color get skin2 => const Color(0xFFB57F5A); // in shade
  Color get skin3 => const Color(0xFF9E6C4D); // the far side
  Color get hair2 => Color.lerp(hair, const Color(0xFFFFFFFF), 0.12)!;

  static Color _dark(Color c, double by) =>
      Color.lerp(c, const Color(0xFF000000), by)!;
  Color get top2 => _dark(top, 0.18);
  Color get low2 => _dark(low, 0.22);
  Color get low3 => _dark(low, 0.32);
  Color get shoe3 => Color.lerp(shoe, low, 0.28)!;
  Color get sole3 => _dark(sole, 0.25);

  /// A muscle that works [level] of its best, at the [effort] of this moment.
  Color working(double level, double effort) => level >= 0.75
      ? Color.lerp(rest, muscle, effort)!
      : Color.lerp(help, help2, effort)!;
}

/// Puts flat shapes on a canvas.
class Pen {
  final Canvas canvas;

  const Pen(this.canvas);

  void call(Path path, Color color, [double opacity = 1]) {
    if (opacity <= 0) return;
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: opacity));
  }

  /// The same with [at] as the middle, turned by [degrees].
  void at(Pt at, double degrees, void Function() draw) {
    canvas
      ..save()
      ..translate(at.x, -at.y)
      ..rotate(degrees * rad);
    draw();
    canvas.restore();
  }

  void mirrored(void Function() draw) {
    canvas
      ..save()
      ..scale(-1, 1);
    draw();
    canvas.restore();
  }

  void both(Path path, Color color, [double opacity = 1]) {
    this(path, color, opacity);
    mirrored(() => this(path, color, opacity));
  }
}

// ── The body ──

const _thigh = 44.0, _shank = 43.0, _torso = 50.0, _arm = 30.0, _grip = 33.0;
const _armWide = 0.94, _legWide = 0.97, _wide = 0.97;

const Widths _thighSide = [
  (0, 9.6, 11.4), (0.12, 10.1, 11.8), (0.3, 10.3, 10.6), (0.48, 9.9, 8.9), //
  (0.66, 8.6, 7.2), (0.82, 7, 6), (0.93, 6.2, 5.4), (1, 6.3, 5.2),
];
const Widths _shankSide = [
  (0, 6, 5.2), (0.08, 5.6, 5.6), (0.18, 5, 7.2), (0.29, 4.7, 8.1), //
  (0.41, 4.5, 7.5), (0.55, 4.1, 5.6), (0.7, 3.6, 3.9), (0.85, 3.3, 3.3),
  (1, 3.6, 3.7),
];
const Widths _armSide = [
  (-0.2, 0.2, 0.2), (-0.17, 3.1, 3.3), (-0.08, 5.6, 5.5), (0.05, 7.1, 6.8), //
  (0.18, 7.1, 6.9), (0.33, 6, 6.4), (0.5, 5.3, 6.1), (0.68, 5.1, 5.4),
  (0.85, 4.4, 4.5), (1, 4.1, 4.3),
];
const Widths _foreSide = [
  (0, 4.3, 4.3), (0.1, 4.9, 4.5), (0.24, 5, 4.6), (0.42, 4.4, 4.1), //
  (0.62, 3.5, 3.4), (0.82, 2.8, 2.8), (1, 2.7, 2.7),
];
const Widths _thighFront = [
  (0, 7.6, 8.4), (0.12, 8.6, 8.6), (0.3, 9.1, 8.3), (0.48, 8.6, 7.5), //
  (0.66, 7.5, 6.7), (0.82, 6.1, 6.5), (0.93, 5.5, 5.7), (1, 5.4, 5.3),
];
const Widths shankFront = [
  (0, 5.3, 5.1), (0.08, 5.3, 5.3), (0.18, 6, 5.9), (0.3, 6.3, 6.4), //
  (0.42, 5.7, 6), (0.55, 4.6, 4.7), (0.7, 3.5, 3.5), (0.85, 3, 3),
  (1, 3.1, 3.3),
];
const Widths _armFront = [
  (-0.2, 0.3, 0.3), (-0.17, 3.8, 2.6), (-0.08, 6.5, 4.4), (0.05, 8, 5.6), //
  (0.2, 7.9, 6.1), (0.35, 6.7, 6.3), (0.5, 6, 6.2), (0.68, 5.8, 5.9),
  (0.85, 5, 5), (1, 4.9, 4.7),
];
const Widths _foreFront = [
  (0, 5.3, 4.9), (0.12, 6.2, 5.4), (0.26, 6.1, 5.4), (0.45, 5, 4.7), //
  (0.65, 3.9, 3.7), (0.85, 3.1, 3.1), (1, 3.1, 3.1),
];

// The torso from the hip joint: up the spine, and to the front.
const _torsoFront = [
  Pt(-8, 4), Pt(-4, 9), Pt(2, 10.4), Pt(9, 10.4), Pt(16, 9.8), Pt(23, 10.2), //
  Pt(30, 12), Pt(36, 13.9), Pt(41, 13.8), Pt(46, 11), Pt(50.5, 7.5),
];
const _torsoBack = [
  Pt(55, -5.6), Pt(52, -8.6), Pt(47, -11.6), Pt(41, -12.9), Pt(34, -12.7), //
  Pt(27, -11.1), Pt(20, -9.3), Pt(13, -9.2), Pt(7, -11.3), Pt(1, -12.3),
  Pt(-5, -11),
];

final _head = svgPath(
  'M-5 13C-9 8.6-10.7 2.8-10.1-3C-9.4-9-4.6-12.3 1-12.2C6.2-12.1 9.2-9 9.5-5.2C9.6-3.6 9.5-2.6 9.6-1.7C9.7-1 9.3-.5 9.7.3L12 3.5C12.3 4.2 11.5 4.8 10.4 4.9C10.3 5.6 11 6.1 10.9 6.8C10.8 7.3 10.2 7.3 10.2 7.6C10.6 8 10.5 8.8 9.9 9.2C10.2 10.4 10.1 12.4 7.9 13C5.6 13.4 2.6 12 .6 10.4C-.4 11.4-1.4 12.6-1.6 14.4Z',
);
final _hair = svgPath(
  'M9.3-6.2C9.2-11 4.6-13.8-.4-13.6C-6.8-13.4-11.1-8.9-11.2-2.8C-11.2 1.6-10.2 5.6-8 8.9C-6.6 8.2-5.6 6.6-5.3 4.8C-6.4 3-5.6.6-3.8.3C-2.7.2-2.2 1-1.9 2.2C-.9 1.6-.5 0-.5-2.2C-.4-4.2.6-5.4 2.2-5.9C4.6-6.7 7.2-6.9 9.3-6.2Z',
);
final _headFront = svgPath(
  'M0-12.3C5.4-12.3 8.4-8.4 8.3-3C8.3-1.9 8.2-1 8.1-.1C9-.5 9.6.3 9.3 1.7C9 3.4 8.4 4.4 7.5 4.2C6.9 7.4 5.4 9.8 3.4 11.6C1.5 13.2-1.5 13.2-3.4 11.6C-5.4 9.8-6.9 7.4-7.5 4.2C-8.4 4.4-9 3.4-9.3 1.7C-9.6.3-9-.5-8.1-.1C-8.2-1-8.3-1.9-8.3-3C-8.4-8.4-5.4-12.3 0-12.3Z',
);
final _hairFront = svgPath(
  'M-8.5 .4C-9.9-5-8.2-13.6 0-13.7C8.2-13.6 9.9-5 8.5 .4C7.6-.6 7.5-2.6 7-4.8C5.4-7 2.8-7.4 0-7.4C-2.8-7.4-5.4-7-7-4.8C-7.5-2.6-7.6-.6-8.5 .4Z',
);
final _hairBack = svgPath(
  'M0-13.7C7.4-13.6 9.6-7.6 8.8-1.2C8.5 2.6 7 7.4 4.6 9.6C2 8.3-2 8.3-4.6 9.6C-7 7.4-8.5 2.6-8.8-1.2C-9.6-7.6-7.4-13.6 0-13.7Z',
);
final _shoeFront = svgPath(
  'M-4.4-5.5C-5-1-6 2-6 4.6C-6 6.4-4.6 7 0 7C4.6 7 6 6.4 6 4.6C6 2 5-1 4.4-5.5Z',
);
final _soleFront = svgPath(
  'M-6.3 4.9C-4 6 4 6 6.3 4.9L6 7.6C3 8.3-3 8.3-6 7.6Z',
);
final shoeBack = svgPath('M-4-6C-4.6-2-5 2-5 6L5 6C5 2 4.6-2 4-6Z');
final soleBack = svgPath('M-5.3 4.6L5.3 4.6L5.1 7.8L-5.1 7.8Z');
final _soleHanging = svgPath(
  'M-3.4 1C-4 6-3.6 10-2.6 12C-1.6 14.2 1.6 14.2 2.6 12C3.6 10 4 6 3.4 1C2-1-2-1-3.4 1Z',
);
final _shoeHanging = svgPath(
  'M-4-6C-4.8-1-5 7-3.6 12C-2.4 15 2.4 15 3.6 12C5 7 4.8-1 4-6Z',
);
final _footFront = svgPath(
  'M-2.8-8C-3-4-5.6-1-6.4 3.4C-6.8 6-5 7.4-1 7.4C3 7.4 4.6 6.4 4.4 4C4 0 3-4 2.8-8Z',
);
final _footBack = svgPath(
  'M-2.8-8C-3-3-4.6 1-4.6 4C-4.6 6.6-3 7.6 0 7.6C3 7.6 4.6 6.6 4.6 4C4.6 1 3-3 2.8-8Z',
);

/// How wide the torso is [up] the spine.
double _girth(double up) => up < 14
    ? lerp(1, 0.95, ease((up - 2) / 12))
    : lerp(0.95, 0.96, ease((up - 22) / 12));

/// The near and far sides sit a little apart, as if you stood slightly in
/// front of the lifter.
Pt deep(Pt p, double z) => Pt(p.x - 0.2 * z, p.y - 0.05 * z);

/// One moment of [lift], on a canvas in centimetres. [p] is 0 at the start and
/// 1 at the other end; [effort] is how hard the muscles work.
void paintLift(
  Canvas canvas,
  Lift lift,
  double p,
  double effort,
  FigureColors colors,
) {
  final gear = Gear(Pen(canvas), colors);
  Color lit(double level) => colors.working(level, effort);
  switch (lift.pose(p)) {
    case final SidePose q:
      _side(gear, lift, q, lit);
    case final FrontPose q:
      _frontal(gear, lift, q, lit);
  }
}

void _side(Gear g, Lift ex, SidePose pose, Color Function(double) lit) {
  final pen = g.pen, c = g.colors;
  final hip = pose.hip, up = dir(pose.lean);
  final fr = Pt(up.y, -up.x);
  Pt on(double a, double f) => hip + up * a + fr * f;
  final shoulder = on(_torso, pose.shrug);
  void muscle(Muscle m, Path Function(List<Pt>) map) {
    final level = ex.hit[m];
    if (level == null) return;
    for (final q in sideMuscles[m]!) {
      pen(map(q), lit(level));
    }
  }

  void leg(Leg leg, bool far) {
    final z = far ? -9.0 : 9.0;
    final h = deep(hip, z * 0.55), a = deep(leg.ankle, leg.z ?? z);
    final k = leg.knee == null
        ? joint(h, a, _thigh, _shank, 1)
        : deep(leg.knee!, leg.z ?? z);
    final l = Limb(h, k, a, _thighSide, _shankSide, _legWide);
    // The seat: round from the back of the pelvis to the back of the thigh,
    // however far the hip folds.
    final b0 = -fr, b1 = -l.n1;
    var turn =
        atan2(b0.x * b1.y - b0.y * b1.x, b0.x * b1.x + b0.y * b1.y) / rad;
    if (turn < -60) turn += 360;
    final sw = max(0.0, turn);
    List<Pt> fan(double r0, double r1) {
      final n = (sw / 26).round();
      return [
        for (var i = 0; i <= n; i++)
          () {
            final u = n == 0 ? 0.5 : i / n;
            final r =
                lerp(r0, lerp(r0, r1, clamp01(turn / 40)), u) +
                sin(pi * u) * 0.8;
            return h + b0.turned(-turn * u) * r;
          }(),
      ];
    }

    final w = _girth(9);
    final seat = [
      h + up * 9.5 + fr * ((far ? 4 : 9.4) * w),
      h + up * 9.5 - fr * ((far ? 8 : 10.2) * w),
      h + up * 5 - fr * 11.8,
      ...fan(12.5, 12.2),
    ];
    final tail = seat.skip(1).toList().reversed;
    pen(blob([...l.outline, ...tail, seat[0]]), far ? c.skin3 : c.skin);
    if (!far) pen(l.shade(-0.42), c.skin2);
    _shoe(
      pen,
      a,
      leg.heel,
      leg.toe,
      far ? c.shoe3 : c.shoe,
      far ? c.sole3 : c.sole,
    );
    Pt shorts(double t, double v, [bool sharp = false]) =>
        l.onUpper(t, v * 1.07, sharp);
    pen(
      blob([
        for (final t in const [0.0, 0.12, 0.3, 0.44]) shorts(t, 1),
        shorts(0.53, 1.02, true),
        shorts(0.5, -1.03, true),
        for (final t in const [0.4, 0.26, 0.12]) shorts(t, -1),
        ...tail,
        seat[0],
      ]),
      far ? c.low3 : c.low,
    );
    if (far) return;
    pen(
      blob([
        shorts(0.5, -1, true),
        for (final t in const [0.4, 0.26, 0.12]) shorts(t, -1),
        ...fan(12.5, 12.2).reversed,
        h + b0.turned(-sw * 0.5) * 5,
        shorts(0.3, -0.35),
        shorts(0.5, -0.3, true),
      ]),
      c.low2,
    );
    if (ex.hit[Muscle.glutes] case final level?) {
      pen(
        blob([
          (h + up * 9 - fr * 4).corner,
          h + up * 5 - fr * 11.2,
          ...fan(12.2, 11.8),
          l.onUpper(0.21, -0.95, true),
          l.onUpper(0.18, -0.4),
          h + b0.turned(-sw * 0.62) * lerp(3, -3, clamp01(turn / 130)),
          h + up * 5 + fr * lerp(-1.5, 0.5, clamp01(turn / 130)),
        ]),
        lit(level),
      );
    }
    muscle(Muscle.hamstrings, l.muscleUp);
    muscle(Muscle.quads, l.muscleUp);
    muscle(Muscle.calves, l.muscleLow);
  }

  /// Returns the hand, which goes over what it holds.
  void Function() arm(Arm arm, bool far) {
    final z = far ? -17.0 : 17.0;
    final s = deep(shoulder, z) + arm.shift;
    final h = deep(arm.grip, arm.z ?? z);
    final e = arm.elbow == null
        ? joint(s, h, arm.upper ?? _arm, arm.fore ?? _grip, arm.side)
        : deep(arm.elbow!, z);
    final d = (h - e).unit, u = (e - s).unit;
    final bent = clamp01(
      acos((u.x * d.x + u.y * d.y).clamp(-1, 1)) / rad / 130,
    );
    final l = Limb(
      s,
      e,
      arm.flat ? h : h - d * 7,
      _armSide,
      _foreSide,
      _armWide,
      bent * 1.5,
    );
    final skin = far ? c.skin3 : c.skin;
    pen(l.skin, skin);
    if (!far) {
      pen(l.shade(-0.4, 0.1), c.skin2);
      for (final m in const [
        Muscle.biceps,
        Muscle.triceps,
        Muscle.rearDelts,
        Muscle.frontDelts,
        Muscle.sideDelts,
      ]) {
        muscle(m, l.muscleUp);
      }
      final fold = bent > 0.55 ? clamp01((l.bend.abs() - 0.5) * 4) : 0.0;
      pen(l.over, skin, fold);
      pen(l.overShade(-0.97), c.skin2, fold);
      muscle(Muscle.forearms, l.muscleLow);
    }
    return () => _hand(pen, h, d, arm.flat, skin, far ? c.skin3 : c.skin2);
  }

  pen(disc(Pt(pose.shadowAt, -1.2), pose.shadow, 2.6), c.shadow);
  ex.back?.call(g, pose);
  leg(pose.legs.$2, true);
  final farHand = arm(pose.arms.$2, true);
  ex.midFar?.call(g, pose);
  farHand();
  ex.mid?.call(g, pose);

  final turn = pose.lean + pose.head;
  final hu = dir(turn), hf = Pt(hu.y, -hu.x);
  final neck = on(51, 0.4);
  Pt np(double a, double f) => neck + hu * a + hf * f;
  pen(
    blob([
      on(46, 8), on(50, 6.6), np(6, 5.6), np(12, 7), np(14, -3), //
      np(9, -6.2), np(4, -6.8), on(50, -9.5), on(44, -8),
    ]),
    c.skin2,
  );
  pen.at(np(20, 2.6), turn, () {
    pen(_head, c.skin);
    pen(_hair, c.hair);
  });
  Pt body(Pt q) => on(q.x, q.y * _girth(q.x));
  Pt hem(double f) => on(9, f * _girth(9)).corner;
  final front = [for (final q in _torsoFront) body(q)];
  final back = [for (final q in _torsoBack) body(q)];
  pen(
    blob([
      on(12, 10 * _girth(12)),
      ...front.take(4).toList().reversed,
      ...back.skip(7).toList().reversed,
      on(12, -9.4 * _girth(12)),
    ]),
    c.low,
  );
  pen(blob([hem(10.5), ...front.skip(4), ...back.take(7), hem(-10.4)]), c.top);
  pen(
    blob([
      hem(-10.4),
      ...back.take(8).toList().reversed,
      on(50, -4),
      on(40, -7.5),
      on(28, -5.5),
      on(9, -4).corner,
    ]),
    c.top2,
  );
  for (final m in const [
    Muscle.lowerBack,
    Muscle.obliques,
    Muscle.abs,
    Muscle.lats,
    Muscle.traps,
    Muscle.chest,
  ]) {
    muscle(
      m,
      (q) => blob([
        for (final p in q)
          () {
            final at = body(p);
            return Pt(at.x, at.y, p.sharp);
          }(),
      ]),
    );
  }
  leg(pose.legs.$1, false);
  final hand = arm(pose.arms.$1, false);
  ex.grip?.call(g, pose);
  hand();
  ex.front?.call(g, pose);
}

/// A trainer that bends at the ball of the foot, with the heel [up] and the
/// toes bent back by [toe] degrees.
void _shoe(Pen pen, Pt ankle, double up, double toe, Color color, Color sole) {
  Pt f(Pt p) {
    var q = p;
    if (p.x > 9 && toe != 0) {
      q =
          const Pt(11, -7) +
          Pt(p.x - 11, p.y + 7).turned(-toe * clamp01((p.x - 9) / 8));
    }
    final r = ankle + q.turned(up);
    return Pt(r.x, r.y, p.sharp);
  }

  const upper = [
    Pt(-4.8, 4, true), Pt(-6, 0), Pt(-7.2, -4.5), Pt(-6.6, -6.6), //
    Pt(3, -6.8), Pt(11, -6.8), Pt(20, -6.6), Pt(21.4, -4.9), Pt(19.4, -2.2),
    Pt(13.5, 0), Pt(8, 2.6), Pt(4.9, 5, true),
  ];
  const under = [
    Pt(-7.4, -5.2), Pt(-3, -5.9), Pt(5, -5.6), Pt(12, -5.8), Pt(18, -5.6), //
    Pt(21.8, -5), Pt(21.6, -7.2), Pt(18, -8), Pt(11, -8), Pt(2, -8),
    Pt(-5, -8), Pt(-7.4, -7.2),
  ];
  pen(blob([for (final p in upper) f(p)]), color);
  pen(blob([for (final p in under) f(p)]), sole);
}

void _hand(Pen pen, Pt h, Pt d, bool flat, Color skin, Color skin2) {
  if (flat) {
    const palm = [
      Pt(-2, 2.8), Pt(-2.4, 0.4), Pt(-2, -1.6), Pt(4, -1.9), Pt(10, -1.9), //
      Pt(14, -1.5), Pt(14, 0), Pt(9, 1.2), Pt(4, 2.8), Pt(1.6, 4),
    ];
    pen(blob([for (final p in palm) h + p]), skin);
    return;
  }
  final n = d.front;
  Pt q(double a, double b) => h + d * a + n * b;
  pen(
    blob([
      q(-7, 2.6), q(-7, -2.6), q(-3.4, -3.9), q(1, -4.5), q(3.9, -3.3), //
      q(4.6, 0), q(3.8, 3.4), q(0.4, 4.5), q(-3.6, 3.8),
    ]),
    skin,
  );
  pen(
    blob([
      q(-3.4, 1.6), q(-1, 3.6), q(1.9, 3.4), q(2.6, 1.2), q(0.6, 0.4), //
      q(-1.6, 0),
    ]),
    skin2,
  );
}

/// Both halves of an outline that starts and ends in the middle.
List<Pt> _whole(List<Pt> q) => [
  ...q,
  for (final p in q.reversed)
    if (p.x > 0.01) Pt(-p.x, p.y, p.sharp),
];

void _frontal(Gear g, Lift ex, FrontPose pose, Color Function(double) lit) {
  final pen = g.pen, c = g.colors;
  final behind = ex.fromBehind;
  final muscles = behind ? backMuscles : frontMuscles;
  final y = pose.hipY, up = pose.head;
  final s = Pt(pose.shoulder.x * _wide, pose.shoulder.y);
  final dx = s.x - 20, dy = s.y - y - 50;
  // The torso follows the shoulders as they rise and close.
  Pt body(Pt q) {
    final e =
        clamp01((q.y - 30) / 20) * clamp01((q.x.abs() - 5) / 12) * q.x.sign;
    return Pt(q.x * _girth(q.y) + dx * e, y + q.y + dy * e.abs(), q.sharp);
  }

  void muscle(
    Muscle m,
    Path Function(List<Pt>) map, [
    void Function(Path, Color)? draw,
  ]) {
    final level = ex.hit[m];
    if (level == null) return;
    for (final q in muscles[m] ?? const <List<Pt>>[]) {
      (draw ?? pen.both)(map(q), lit(level));
    }
  }

  // Each half by itself when they differ.
  void halves(
    void Function(
      FrontPose half,
      void Function(Path, Color) draw,
      void Function(void Function()) place,
    )
    paint,
  ) {
    void right(void Function() draw) => draw();
    final left = pose.left;
    if (left == null) {
      return paint(pose, pen.both, (draw) {
        draw();
        pen.mirrored(draw);
      });
    }
    paint(
      left,
      (path, color) => pen.mirrored(() => pen(path, color)),
      pen.mirrored,
    );
    paint(pose, pen.call, right);
  }

  // The body may lean, lie or stand beside the middle; equipment does not.
  void enter({bool top = false}) {
    pen.canvas
      ..save()
      ..translate(pose.shift, -pose.rise)
      ..rotate(-pose.roll * rad);
    if (!top) return;
    pen.canvas
      ..translate(0, -y)
      ..rotate(-pose.tilt * rad)
      ..translate(0, y);
  }

  void leave() => pen.canvas.restore();

  if (!pose.hangs) pen(disc(const Pt(0, -1), pose.shadow, 2.6), c.shadow);
  ex.back?.call(g, pose);
  enter();
  halves((half, draw, place) {
    final FrontPose(:knee, :ankle) = half;
    if (knee == null || ankle == null) return;
    final l = Limb(Pt(9.4, y), knee, ankle, _thighFront, shankFront, _legWide);
    Pt e(double t, double v, [bool sharp = false]) =>
        l.onUpper(t, v * 1.07, sharp);
    draw(l.skin, c.skin);
    draw(l.shade(-0.3), c.skin2);
    void foot() => pen.at(ankle, 0, () {
      pen(
        pose.hangs
            ? _shoeHanging
            : behind
            ? shoeBack
            : _shoeFront,
        c.shoe,
      );
      pen(
        pose.hangs
            ? _soleHanging
            : behind
            ? soleBack
            : _soleFront,
        c.sole,
      );
    });
    place(foot);
    draw(
      blob([
        e(0, 1),
        e(0.12, 1),
        e(0.3, 1),
        e(0.5, 1.03, true),
        e(0.47, -1.02, true),
        e(0.3, -1),
        e(0.12, -1),
        Pt(0.2, y - 5),
        Pt(0.2, y + 8),
        Pt(14.4 * _girth(8), y + 8),
        Pt(16.6 * _girth(4), y + 4),
      ]),
      c.low,
    );
    draw(
      blob([
        e(0.02, -0.7),
        e(0.47, -0.4, true),
        e(0.47, -1.02, true),
        e(0.3, -1),
        e(0.12, -1),
        Pt(0.2, y - 5),
      ]),
      c.low2,
    );
    // The outside of the hip and the inside of the thigh have no shape of
    // their own on the map.
    if (!behind) {
      if (ex.hit[Muscle.glutes] case final level?) {
        draw(
          blob([
            e(0, 0.98),
            e(0.14, 0.98),
            e(0.34, 0.9),
            e(0.2, 0.3),
            e(0, 0.35),
          ]),
          lit(level),
        );
      }
      if (ex.hit[Muscle.hamstrings] case final level? when level > 0.5) {
        draw(
          blob([
            e(0.16, -0.95), e(0.4, -0.95), e(0.66, -0.88), e(0.8, -0.7), //
            e(0.5, -0.25), e(0.22, -0.3),
          ]),
          lit(level),
        );
      }
    }
    muscle(Muscle.quads, l.muscleUp, draw);
    muscle(Muscle.hamstrings, l.muscleUp, draw);
    muscle(Muscle.calves, l.muscleLow, draw);
  });
  leave();
  ex.seat?.call(g, pose);
  enter(top: true);
  if (!behind) {
    pen(
      blob([
        Pt(-6, y + 46),
        Pt(-5.8, y + 62 + up),
        Pt(5.8, y + 62 + up),
        Pt(6, y + 46),
      ]),
      c.skin2,
    );
  }
  pen(
    blob(
      _whole([
        for (final q in const [
          Pt(0.01, 50), Pt(14, 50), Pt(15.5, 53.2), Pt(9.4, 55.4), //
          Pt(6.2, 58.6), Pt(5.6, 63),
        ])
          body(q) + Pt(0, q.y > 58 ? up : 0),
      ]),
    ),
    behind ? c.skin : c.skin2,
  );
  pen(
    blob(
      _whole([
        for (final q in const [
          Pt(0, -3), Pt(8, -4.6), Pt(14.6, -3.2), Pt(16.8, 1.4), //
          Pt(15.4, 6.6), Pt(13.2, 11), Pt(0.01, 11),
        ])
          Pt(q.x * _girth(q.y), y + q.y),
      ]),
    ),
    c.low,
  );
  pen(
    blob([
      for (final q in _whole([
        const Pt(0.01, 8.2), const Pt(13.6, 9), const Pt(13.2, 15), //
        const Pt(14.9, 23), const Pt(17.8, 31), const Pt(19.6, 38.6),
        const Pt(17.6, 44), const Pt(15, 49.4), const Pt(13.4, 54),
        const Pt(9.8, 55.6),
        if (behind) ...const [Pt(4.6, 54.6), Pt(0.01, 52.6)] else ...const [
          Pt(6, 54.6),
          Pt(4.4, 49.6),
          Pt(0.01, 47.6),
        ],
      ]))
        body(q),
    ]),
    c.top,
  );
  pen.both(
    blob([
      for (final q in const [
        Pt(13.6, 9, true), Pt(13.2, 15), Pt(14.9, 23), Pt(17.8, 31), //
        Pt(19.6, 38.6), Pt(17.6, 44), Pt(15.6, 42), Pt(14, 34), Pt(11, 24),
        Pt(9.6, 16), Pt(9.8, 9, true),
      ])
        body(q),
    ]),
    c.top2,
  );
  if (!behind) {
    pen.both(
      blob([
        for (final q in const [
          Pt(1, 35.4), Pt(6, 33.4), Pt(13, 34.6), Pt(17.6, 39, true), //
          Pt(12.6, 33.2), Pt(6, 31.9), Pt(1, 33.8),
        ])
          body(q),
      ]),
      c.top2,
    );
  }
  for (final m in const [
    Muscle.glutes,
    Muscle.lowerBack,
    Muscle.obliques,
    Muscle.abs,
    Muscle.lats,
    Muscle.traps,
    Muscle.chest,
  ]) {
    muscle(m, (q) => blob([for (final p in q) body(p)]));
  }
  leave();
  ex.mid?.call(g, pose);
  enter(top: true);
  void head() {
    if (behind) {
      pen(
        blob([
          Pt(-5.6, y + 57),
          Pt(-5.4, y + 65 + up),
          Pt(5.4, y + 65 + up),
          Pt(5.6, y + 57),
        ]),
        c.skin,
      );
    }
    pen.at(Pt(0, y + 71 + up), 0, () {
      pen(_headFront, c.skin);
      pen(behind ? _hairBack : _hairFront, c.hair);
    });
  }

  if (!pose.hangs) head();
  halves((half, draw, _) {
    final d = (half.grip - half.elbow).unit;
    final l = Limb(
      s,
      half.elbow,
      half.grip - d * 7,
      _armFront,
      _foreFront,
      _armWide,
    );
    draw(l.skin, c.skin);
    draw(l.shade(-0.35, 0.15), c.skin2);
    for (final m in [
      Muscle.biceps,
      Muscle.triceps,
      behind ? Muscle.rearDelts : Muscle.frontDelts,
      Muscle.sideDelts,
    ]) {
      muscle(
        m,
        (q) => blob([for (final p in q) l.onUpper(p.x, p.y, p.sharp)]),
        draw,
      );
    }
    final a = (half.elbow - s).unit;
    if (a.x * d.x + a.y * d.y < -0.35) {
      draw(l.over, c.skin);
      draw(l.overShade(-0.97), c.skin2);
    }
    muscle(
      Muscle.forearms,
      (q) => blob([for (final p in q) l.onLower(p.x, p.y, p.sharp)]),
      draw,
    );
  });
  if (pose.hangs) head();
  leave();
  ex.front?.call(g, pose);
  enter(top: true);
  halves((half, draw, _) {
    final d = (half.grip - half.elbow).unit, n = d.front;
    Pt q(double a, double b) => half.grip + d * a + n * b;
    draw(
      blob([
        q(-7, 2.8), q(-7, -2.8), q(-3, -4.3), q(1.4, -4.5), q(4, -3.6), //
        q(4.6, 0), q(4, 3.6), q(1.4, 4.5), q(-3, 4.3),
      ]),
      c.skin,
    );
    for (final k in const [-1.1, 1.1]) {
      draw(bar(q(3.6, k), q(-0.6, k), 0.5), c.skin2);
    }
  });
  leave();
  ex.over?.call(g, pose);
}

// ── What is lifted ──

class Gear {
  final Pen pen;
  final FigureColors colors;

  const Gear(this.pen, this.colors);

  // Where a bar that goes away from you points on the picture.
  static final _away = atan2(0.05, 0.2) / rad;

  /// A round thing seen from any angle: [at] is the middle of its near face,
  /// [angle] its axis on the picture, and [k] is 1 end-on and 0 side-on.
  void cylinder(
    Pt at,
    double angle,
    double k,
    double r,
    double length,
    Color face,
    Color edge, [
    double rim = 0,
  ]) => pen.at(at, angle, () {
    final near = Rect.fromCenter(
      center: Offset.zero,
      width: 2 * r * k,
      height: 2 * r,
    );
    pen(
      Path()
        ..arcTo(near, -pi / 2, -pi, false)
        ..arcTo(near.translate(length, 0), pi / 2, -pi, false)
        ..close(),
      edge,
    );
    pen(Path()..addOval(near), face);
    if (rim > 0) pen(disc(const Pt(0, 0), rim * k, rim), edge);
  });

  /// The barbell of a side view, far half first, so the lifter stands between
  /// the two. The plates are smaller with [k].
  void barbellFar(Pt p, [double k = 1]) {
    final c = colors;
    cylinder(deep(p, -66), -_away, 0.97, 22.5 * k, 3.2, c.gear2, c.gear3);
    cylinder(deep(p, -62), -_away, 0.97, 19.35 * k, 3, c.gear, c.gear3, 5);
    pen(bar(deep(p, -64), deep(p, 30), 2.8), c.metal);
  }

  void barbellNear(Pt p, [double k = 1]) {
    final c = colors;
    pen(bar(deep(p, 24), deep(p, 58), 2.8), c.metal);
    cylinder(deep(p, 74), -_away, 0.97, 2.5, 4.4, c.metal, c.metal2);
    cylinder(deep(p, 56), -_away, 0.97, 3.3, 1.6, c.gear2, c.gear3);
  }

  /// Hangs [way] from the hand at [p].
  void kettlebell(Pt p, double way, {bool dim = false}) {
    final c = colors, at = p + dir(way) * 13.5;
    pen(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(disc(p + dir(way) * 3.4, 7), Offset.zero)
        ..addPath(disc(p + dir(way) * 3.4, 4.2), Offset.zero),
      dim ? c.gear3 : c.gear2,
    );
    pen(disc(at, 9.6), dim ? c.gear3 : c.gear);
    if (!dim) pen(disc(at + const Pt(-2, 1.6), 4.4), c.gear2);
  }

  /// A single plate with its face to you.
  void plate(Pt p, double r) =>
      cylinder(p, -_away, 0.97, r, 3.4, colors.gear, colors.gear2, r * 0.2);

  void ring(Pt p) => pen(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(disc(p + const Pt(0, 6), 8.4), Offset.zero)
      ..addPath(disc(p + const Pt(0, 6), 5.8), Offset.zero),
    colors.gear,
  );

  /// The barbell of a front view: plates from the side.
  void barbellWide(double y, double half) {
    final c = colors;
    pen(box(-half, y - 1.4, half * 2, 2.8, 1.4), c.metal);
    for (final (x, w, r, color) in [
      (half - 20, 2.4, 3.6, c.gear2),
      (half - 17, 5.0, 22.5, c.gear),
      (half - 11.4, 4.4, 18.0, c.gear2),
    ]) {
      pen.both(box(x, y - r, w, r * 2, 1.8), color);
    }
  }

  /// A dumbbell at [angle] on the picture; [k] is 1 when it points at you.
  /// The hand goes between its far and near parts.
  void dumbbell(
    Pt p,
    double angle, {
    double k = 0.12,
    double r = 7.2,
    bool far = true,
    bool near = true,
    bool dim = false,
  }) {
    final c = colors;
    final (c1, c2) = dim ? (c.gear3, c.gear3) : (c.gear, c.gear2);
    final cs = sqrt(1 - k * k);
    final u = Pt(cos(angle * rad), sin(angle * rad));
    final h = 5.4 * cs + 1.2 * k, l = 6.5 * cs + 1.6 * k;
    final v = k > 0.5 ? const Pt(-0.9, -0.4) : const Pt(0, 0);
    if (far) {
      cylinder(p + u * h - v * (3 * k), -angle, k, r, l, c2, c.gear3);
      pen(bar(p + u * (h + 1), p - u * (h + 1), 3), c.metal);
    }
    if (near) {
      cylinder(
        p - u * (h + l) + v * (3 * k),
        -angle,
        k,
        r,
        l,
        c1,
        c2,
        k > 0.5 && !dim ? 2.6 : 0,
      );
    }
  }
}

// ── The muscle map ──

/// A standing body, cut into its muscles. The same for every picture, so it is
/// worked out once.
class Anatomy {
  /// The space one body needs, in centimetres on the canvas.
  static const size = Size(100, 184);

  final List<Path> body = [];
  final List<Path> quiet = [];
  final Map<Muscle, Path> muscles = {};

  static final front = Anatomy._(behind: false);
  static final back = Anatomy._(behind: true);

  Anatomy._({required bool behind}) {
    const y = 95.0;
    const s = Pt(20 * _wide, 145);
    final e = s + dir(163) * _arm, w = e + dir(168) * 26;
    final d = (w - e).unit, n = d.front;
    final arm = Limb(s, e, w, _armFront, _foreFront, _armWide);
    final leg = Limb(
      const Pt(9.4, y),
      const Pt(11, 51.5),
      const Pt(12, 9),
      _thighFront,
      shankFront,
      _legWide,
    );
    Pt torso(Pt q) => Pt(
      q.x * _girth(q.y) +
          (s.x - 20) * clamp01((q.y - 30) / 20) * clamp01((q.x - 5) / 12),
      y + q.y,
      q.sharp,
    );
    Pt h(double a, double b) => w + d * a + n * b;
    // Everything stands in the middle of [size], with the feet near its edge.
    Path place(Path half, {bool mirror = true}) {
      final whole = Path()..addPath(half, Offset.zero);
      if (mirror) {
        whole.addPath(
          half,
          Offset.zero,
          matrix4: (Matrix4.identity()..scaleByDouble(-1, 1, 1, 1)).storage,
        );
      }
      return whole.shift(const Offset(50, 182));
    }

    final outline = [
      for (final q in const [
        Pt(0.01, 64), Pt(5.3, 63.4), Pt(6, 57.6), Pt(9.8, 55.4), Pt(15, 54), //
        Pt(19, 50), Pt(19.6, 40), Pt(17.8, 31), Pt(14.9, 23), Pt(13.4, 15),
        Pt(14.6, 8), Pt(17.2, 1.4), Pt(17.6, -6), Pt(8, -12), Pt(0.01, -9),
      ])
        torso(q),
    ];
    final foot = behind ? _footBack : _footFront.transform(_flip);
    body.addAll([
      place(blob(_whole(outline)), mirror: false),
      place(blob([...leg.outline, const Pt(4, y - 6)])),
      place(arm.skin),
      place(
        blob([
          h(-1, 3), h(4, 3.8), h(8.6, 4), h(13, 3.5), h(16.6, 2.2), //
          h(17.2, 0), h(15.4, -2), h(11, -3.2), h(9.4, -4.2), h(11.4, -5.6),
          h(10.4, -6.7), h(6.6, -5.9), h(3, -4.2), h(-1, -3),
        ]),
      ),
      place(foot.shift(const Offset(12, -8))),
      place(_headFront.shift(const Offset(0, -(y + 71))), mirror: false),
    ]);
    Path torsoPath(List<Pt> q) => blob([for (final p in q) torso(p)]);
    final still = behind ? backQuiet : frontQuiet;
    quiet.addAll([
      for (final q in still.torso) place(torsoPath(q)),
      for (final q in still.leg) place(leg.muscleUp(q)),
      for (final q in still.shin) place(leg.muscleLow(q)),
    ]);
    final table = behind ? backMuscles : frontMuscles;
    for (final m in const [
      Muscle.lowerBack, Muscle.glutes, Muscle.obliques, Muscle.abs, //
      Muscle.lats, Muscle.traps, Muscle.chest, Muscle.quads,
      Muscle.hamstrings, Muscle.calves, Muscle.triceps, Muscle.biceps,
      Muscle.rearDelts, Muscle.frontDelts, Muscle.sideDelts, Muscle.forearms,
    ]) {
      final shapes = table[m];
      if (shapes == null) continue;
      final map = switch (m) {
        Muscle.frontDelts ||
        Muscle.sideDelts ||
        Muscle.rearDelts ||
        Muscle.biceps ||
        Muscle.triceps => arm.muscleUp,
        Muscle.forearms => arm.muscleLow,
        Muscle.quads || Muscle.hamstrings => leg.muscleUp,
        Muscle.calves => leg.muscleLow,
        _ => torsoPath,
      };
      final all = Path();
      for (final q in shapes) {
        all.addPath(place(map(q)), Offset.zero);
      }
      muscles[m] = all;
    }
  }

  static final _flip = (Matrix4.identity()..scaleByDouble(-1, 1, 1, 1)).storage;
}
