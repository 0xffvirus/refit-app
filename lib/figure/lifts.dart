import 'dart:math';
import 'dart:ui';
import 'athlete.dart';
import 'muscles.dart';
import 'shapes.dart';

part 'moves.dart';
part 'lifts_legs.dart';
part 'lifts_push.dart';
part 'lifts_pull.dart';
part 'lifts_core.dart';

class Leg {
  final Pt ankle;

  /// Where it is when the thigh comes towards you; worked out otherwise.
  final Pt? knee;

  /// How far the heel is up and the toes are bent, in degrees.
  final double heel, toe;
  final double? z;

  const Leg(this.ankle, {this.heel = 0, this.toe = 0, this.z, this.knee});
}

class Arm {
  final Pt grip;
  final Pt? elbow;

  /// Shorter than they are when the arm points towards you.
  final double? upper, fore;
  final double? z;

  /// Which way the elbow points.
  final double side;

  /// The palm is on the floor.
  final bool flat;
  final Pt shift;

  const Arm(
    this.grip, {
    this.elbow,
    this.upper,
    this.fore,
    this.z,
    this.side = -1,
    this.flat = false,
    this.shift = const Pt(0, 0),
  });
}

sealed class Pose {
  /// How wide the shadow is, to each side.
  final double shadow;

  const Pose(this.shadow);
}

class SidePose extends Pose {
  final Pt hip;

  /// The angle of the back: 0 is upright and 90 is flat, face down.
  final double lean;
  final double head, shrug, shadowAt;

  /// Near, then far.
  final (Leg, Leg) legs;
  final (Arm, Arm) arms;

  /// Where the bar, or what moves, is.
  final Pt load;

  /// For the machines that follow a limb.
  final Pt knee;
  final double angle;

  const SidePose({
    required this.hip,
    required this.lean,
    this.head = 0,
    this.shrug = 0,
    this.shadowAt = 2,
    double shadow = 34,
    required this.legs,
    required this.arms,
    this.load = const Pt(0, 0),
    this.knee = const Pt(0, 0),
    this.angle = 0,
  }) : super(shadow);

  Pt get shoulder => _shoulder(hip, lean);

  /// Where a hand and an elbow are on the picture.
  Pt hand(bool far) => deep(far ? arms.$2.grip : arms.$1.grip, _depth(far));
  Pt elbow(bool far) {
    final a = far ? arms.$2 : arms.$1, z = far ? -17.0 : 17.0;
    if (a.elbow case final e?) return deep(e, z);
    return joint(
      deep(shoulder, z) + a.shift,
      hand(far),
      a.upper ?? 30,
      a.fore ?? 33,
      a.side,
    );
  }

  double _depth(bool far) =>
      (far ? arms.$2.z : arms.$1.z) ?? (far ? -17.0 : 17.0);
}

/// The right half; the left is the same.
class FrontPose extends Pose {
  final double hipY;
  final Pt shoulder, elbow, grip;
  final Pt? knee, ankle;
  final double head;
  final bool hangs;

  /// The left half, when it does something else.
  final FrontPose? left;

  /// The body above the hips bends to the left by [tilt] degrees, and all of
  /// it turns by [roll] around the feet, and moves by [shift] and [rise].
  final double tilt, shift, rise, roll;

  /// How far the lift is, for machines.
  final double angle;

  const FrontPose({
    required this.hipY,
    required this.shoulder,
    required this.elbow,
    required this.grip,
    this.knee,
    this.ankle,
    this.head = 0,
    this.hangs = false,
    this.left,
    this.tilt = 0,
    this.shift = 0,
    this.rise = 0,
    this.roll = 0,
    this.angle = 0,
    double shadow = 34,
  }) : super(shadow);

  /// The side of [s]: 1 is the right of the picture.
  FrontPose half(double s) => s > 0 ? this : left ?? this;

  /// Where a point of the body is on the picture; [top] is above the hips.
  Pt world(Pt p, {bool top = false}) {
    final h = Pt(0, hipY);
    final q = top ? h + (p - h).turned(-tilt) : p;
    return q.turned(-roll) + Pt(shift, rise);
  }

  Pt hand(double s) => world(half(s).grip.flip(s), top: true);
}

typedef LiftPaint<P extends Pose> = void Function(Gear g, P q);

/// Which way is the work.
enum Effort { go, back, hold }

/// One exercise the figure can do.
class Lift {
  /// How hard each muscle works, 1 is the most.
  final Map<Muscle, double> hit;

  /// Seconds to go there, wait, come back and wait.
  final (double, double, double, double) tempo;
  final Effort effort;

  /// The space it needs on the canvas, and a tighter cut for small pictures.
  final Rect box, crop;

  /// The moment that shows best what it is.
  final double tell;
  final bool fromBehind;
  final Pose Function(double p) pose;

  /// Equipment, from the back of the picture to the front.
  final LiftPaint<Pose>? back, midFar, mid, seat, grip, front, over;

  const Lift._({
    required this.hit,
    required this.tempo,
    required this.effort,
    required this.box,
    required this.crop,
    required this.tell,
    this.fromBehind = false,
    required this.pose,
    this.back,
    this.midFar,
    this.mid,
    this.seat,
    this.grip,
    this.front,
    this.over,
  });

  double get seconds => tempo.$1 + tempo.$2 + tempo.$3 + tempo.$4;

  /// Halfway through the wait at the other end.
  double get turn => (tempo.$1 + tempo.$2 / 2) / seconds;

  /// Where the lift is at [t] of a whole repetition, and how hard the muscles
  /// work there.
  (double, double) moment(double t) {
    final (a, b, d, e) = tempo;
    final x = clamp01(t) * seconds;
    final p = x < a
        ? ease(x / a)
        : x < a + b
        ? effort == Effort.hold
              ? 1 - 0.05 * pow(sin(pi * 2 * (x - a) / b), 2)
              : 1.0
        : x < a + b + d
        ? 1 - ease((x - a - b) / d)
        : 0.0;
    if (effort != Effort.back) return (p, p);
    return (
      p,
      x < a
          ? 0.45 * p
          : x < a + b
          ? 0.45 + 0.4 * ((x - a) / b)
          : x < a + b + d
          ? 0.85 + 0.15 * sin(pi * (x - a - b) / d)
          : 0.85 * (1 - ease((x - a - b - d) / e)),
    );
  }

  /// Which of the three cues belongs to [t]: how to stand, the way out, the
  /// way back.
  int cueAt(double t) {
    final (a, b, _, e) = tempo;
    final x = t * seconds;
    return x < a + b
        ? 1
        : x < seconds - e
        ? 2
        : 0;
  }
}

// ── Ways to stand ──

const _ankle = 8.0, _mid = 8.0; // the middle of the foot, ahead of the ankle
const _foot = Pt(0, _ankle);

/// The hip when the shin leans [shin] forward and the thigh [thigh] back.
Pt _stand(double shin, double thigh) =>
    _foot + dir(shin) * 43 + dir(-thigh) * 44;
Pt _shoulder(Pt hip, double lean) => hip + dir(lean) * 50;

/// Straight arms from [s] to a bar at [x].
Pt _hang(Pt s, double x, [double l = 62.6]) =>
    Pt(x, s.y - sqrt(l * l - (s.x - x) * (s.x - x)));

/// The ankle when the heel is up by [a] and the ball of the foot stays at [x].
Pt _onToes(double x, double a) => Pt(x, 0) + const Pt(-11, 8).turned(a);

(T, T) _both<T>(T x) => (x, x);

LiftPaint<Pose> _on<P extends Pose>(LiftPaint<P> paint) =>
    (g, q) => paint(g, q as P);

Lift _barbell({
  required Map<Muscle, double> hit,
  required (double, double, double, double) tempo,
  required Effort effort,
  required Rect box,
  required Rect crop,
  double tell = 1,
  required SidePose Function(double p) pose,
}) => Lift._(
  hit: hit,
  tempo: tempo,
  effort: effort,
  box: box,
  crop: crop,
  tell: tell,
  pose: pose,
  back: _on<SidePose>((g, q) => g.barbellFar(q.load)),
  front: _on<SidePose>((g, q) => g.barbellNear(q.load)),
);

Pt _onTorso(SidePose q, double a, double f) {
  final u = dir(q.lean);
  return q.hip + u * a + Pt(u.y, -u.x) * f;
}

/// A bone of the legs that hang behind the pulldown seat.
Path _bone(Pt a, Pt b, Widths table) {
  final d = (b - a).unit, n = d.front, l = (b - a).length;
  return blob([
    for (final r in table) a + d * (l * r.$1) + n * r.$2,
    for (final r in table.reversed) a + d * (l * r.$1) - n * r.$3,
  ]);
}

/// How a curl turns the palm up: the dumbbell's angle and how much it points
/// at you.
(double, double) _curled(SidePose q) {
  final t = clamp01(q.angle * 2.2);
  return (lerp(8, 0, t), lerp(0.1, 0.9, t));
}

final _legPress = Lift._(
  hit: const {Muscle.quads: 1, Muscle.glutes: 1, Muscle.hamstrings: 0.4},
  tempo: (1.9, 0.35, 1.2, 0.5),
  effort: Effort.back,
  box: const Rect.fromLTWH(-74, -146, 188, 152),
  crop: const Rect.fromLTWH(-71, -110, 182, 112),
  tell: 1,
  pose: (p) {
    const hip = Pt(0, 36);
    final foot = hip + dir(53) * 83 - dir(45) * (45 * p);
    return SidePose(
      hip: hip,
      lean: -46,
      head: 12,
      shadowAt: 16,
      shadow: 74,
      legs: _both(Leg(foot, heel: -135, z: 11)),
      arms: _both(const Arm(Pt(6, 30), z: 21, upper: 29)),
      load: foot,
    );
  },
  back: _on<SidePose>((g, q) {
    final pen = g.pen, c = g.colors;
    final d = dir(45), t = dir(-45), f = q.load + d * 8.4;
    pen(bar(const Pt(-44, 3), const Pt(104, 3), 5), c.frame);
    pen(bar(const Pt(94, 3), const Pt(94, 72), 5), c.frame);
    pen(bar(const Pt(-30, 3), const Pt(-30, 52), 5), c.frame);
    pen(bar(const Pt(26, 3), const Pt(26, 12), 5), c.frame);
    pen(bar(const Pt(20, 6), const Pt(20, 6) + d * 122, 4.4), c.frame);
    final m = f + d * 13 - t * 2;
    pen(
      poly([f - t * 14, f + t * 24, f + d * 15 + t * 6, f + d * 15 - t * 14]),
      c.frame,
    );
    g.cylinder(deep(m, -40), -14, 0.97, 19, 3.4, c.gear2, c.gear3);
    g.cylinder(deep(m, -34), -14, 0.97, 16, 3, c.gear, c.gear3, 4);
    pen(bar(deep(m, -36), deep(m, 10), 3), c.metal);
    final a = f - t * 15, b = f + t * 29;
    pen(poly([deep(a, -22), deep(b, -22), deep(b, 20), deep(a, 20)]), c.pad2);
  }),
  mid: _on<SidePose>((g, q) {
    final pen = g.pen, c = g.colors;
    pen(bar(_onTorso(q, 2, -17), _onTorso(q, 72, -17), 8), c.pad);
    pen(bar(_onTorso(q, 2, -19.6), _onTorso(q, 72, -19.6), 3), c.pad2);
    pen(bar(const Pt(-8, 18), const Pt(18, 22), 8), c.pad);
    pen(bar(const Pt(-8, 15.4), const Pt(18, 19.4), 3), c.pad2);
  }),
  front: _on<SidePose>((g, q) {
    final d = dir(45), t = dir(-45), f = q.load + d * 8.4;
    g.pen(
      bar(deep(const Pt(6, 30), 21), deep(const Pt(2, 16), 21), 2.6),
      g.colors.metal,
    );
    g.pen(
      bar(deep(f - t * 15, 20) + d * 1.6, deep(f + t * 29, 20) + d * 1.6, 4),
      g.colors.pad,
    );
  }),
);

/// The seat and the tower of a pulldown, with a bar that is [half] to each side.
LiftPaint<FrontPose> _pulldown(double half, {bool bent = true}) => (g, q) {
  final pen = g.pen, c = g.colors, y = q.grip.y;
  pen(box(-7, 2, 14, 214), c.frame);
  pen(box(-32, 0, 64, 5, 2.5), c.frame);
  pen(box(-12, 210, 24, 6, 3), c.frame);
  pen(disc(const Pt(0, 205), 6), c.gear2);
  pen(disc(const Pt(0, 205), 2), c.metal);
  pen(box(-0.8, y + 3, 1.6, 198 - y, 0.8), c.metal);
  final shin = _bone(const Pt(18, 53), const Pt(18.5, 8), [
    (-0.16, 2, 2), (-0.12, 5.2, 5), (0, 6.4, 6.2), (0.1, 6, 5.9), //
    ...shankFront.skip(2),
  ]);
  pen.both(shin, c.skin3);
  pen.both(shoeBack.shift(const Offset(18.5, -8)), c.shoe3);
  pen.both(soleBack.shift(const Offset(18.5, -8)), c.sole3);
  for (final s in const [-1, 1]) {
    pen(box(s * 20.5 - 10.5, 61.5, 21, 9.4, 4.7), c.gear);
    pen(box(s * 20.5 - 10.5, 61.5, 21, 3.6, 1.8), c.gear3);
  }
  pen(box(-12, 64.6, 24, 3, 1.5), c.metal2);
  pen(bar(Pt(-half, y), Pt(half, y), 3), c.metal);
  if (bent) {
    pen.both(bar(Pt(half, y), Pt(half + 9, y - 6), 3), c.metal);
  }
  pen(
    poly([Pt(-4, y + 1), Pt(4, y + 1), Pt(0.8, y + 6), Pt(-0.8, y + 6)]),
    c.metal,
  );
};

void _pulldownSeat(Gear g, Pose _) {
  g.pen(box(-3.5, 2, 7, 38, 1), g.colors.frame);
  g.pen(box(-21, 38.5, 42, 8.8, 4.4), g.colors.pad);
  g.pen(box(-21, 38.5, 42, 3.4, 1.7), g.colors.pad2);
}

/// Every lift that is drawn, by the key its sets are stored with.
final lifts = <String, Lift>{
  'squat': _barbell(
    hit: const {
      Muscle.quads: 1,
      Muscle.glutes: 1,
      Muscle.hamstrings: 0.4,
      Muscle.lowerBack: 0.4,
    },
    tempo: (1.9, 0.35, 1.25, 0.6),
    effort: Effort.back,
    box: const Rect.fromLTWH(-62, -192, 124, 198),
    crop: const Rect.fromLTWH(-37, -118, 91, 121),
    pose: (p) {
      final hip = _stand(lerp(7, 34, pow(p, 0.8).toDouble()), lerp(-3, 99, p));
      const up = 53.5, behind = 8.5;
      final r = sqrt(up * up + behind * behind);
      // The lean that keeps the bar over the middle of the foot.
      final lean = asin((_mid - hip.x) / r) / rad + atan(behind / up) / rad;
      final u = dir(lean);
      final load = Pt(_mid, hip.y + u.y * up + u.x * behind);
      return SidePose(
        hip: hip,
        lean: lean,
        head: lerp(-4, -22, p),
        legs: _both(const Leg(_foot)),
        arms: _both(Arm(load, upper: 25, fore: 27, side: 1, z: 20)),
        load: load,
      );
    },
  ),
  'deadlift': _barbell(
    hit: const {
      Muscle.glutes: 1,
      Muscle.hamstrings: 1,
      Muscle.lowerBack: 1,
      Muscle.quads: 0.4,
      Muscle.traps: 0.4,
      Muscle.lats: 0.4,
    },
    tempo: (1.3, 0.6, 1.8, 0.5),
    effort: Effort.go,
    box: const Rect.fromLTWH(-66, -186, 124, 192),
    crop: const Rect.fromLTWH(-50, -122, 105, 125),
    tell: 0,
    pose: (p) {
      final lean = keys(p, [(0, 65), (0.45, 55), (1, 1)]);
      final hip = _stand(
        keys(p, [(0, 12), (0.45, 1), (1, -1)]),
        keys(p, [(0, 70), (0.45, 42), (1, 2)]),
      );
      final load = _hang(_shoulder(hip, lean), _mid + 1);
      return SidePose(
        hip: hip,
        lean: lean,
        head: lerp(-30, 0, p),
        legs: _both(const Leg(_foot)),
        arms: _both(Arm(load, z: 20)),
        load: load,
      );
    },
  ),
  'romanian_deadlift': _barbell(
    hit: const {
      Muscle.hamstrings: 1,
      Muscle.glutes: 1,
      Muscle.lowerBack: 0.5,
      Muscle.lats: 0.3,
    },
    tempo: (2.1, 0.35, 1.3, 0.5),
    effort: Effort.back,
    box: const Rect.fromLTWH(-66, -186, 124, 192),
    crop: const Rect.fromLTWH(-46, -131, 104, 135),
    pose: (p) {
      final hip = _stand(lerp(-1, -3, p), lerp(2, 37, p));
      final lean = lerp(1, 72, p);
      final load = _hang(_shoulder(hip, lean), _mid + 1);
      return SidePose(
        hip: hip,
        lean: lean,
        head: lerp(0, -18, p),
        legs: _both(const Leg(_foot)),
        arms: _both(Arm(load, z: 20)),
        load: load,
      );
    },
  ),
  'barbell_row': _barbell(
    hit: const {
      Muscle.lats: 1,
      Muscle.traps: 1,
      Muscle.rearDelts: 0.5,
      Muscle.biceps: 0.4,
      Muscle.lowerBack: 0.4,
    },
    tempo: (0.9, 0.45, 1.5, 0.3),
    effort: Effort.go,
    box: const Rect.fromLTWH(-66, -160, 124, 166),
    crop: const Rect.fromLTWH(-43, -147, 96, 150),
    pose: (p) {
      final hip = _stand(2, 38);
      final lean = 62 - 3 * p;
      final u = dir(lean);
      final belly = hip + u * 29 + Pt(u.y, -u.x) * 14.4;
      final load = Pt.mix(_hang(_shoulder(hip, lean), 11), belly, p);
      return SidePose(
        hip: hip,
        lean: lean,
        head: -22,
        legs: _both(const Leg(_foot)),
        arms: _both(
          Arm(
            load,
            z: 22,
            shift: Pt(-2.5 * p, 1.2 * p),
            upper: lerp(30, 27, p),
          ),
        ),
        load: load,
      );
    },
  ),
  'bench_press': Lift._(
    hit: const {Muscle.chest: 1, Muscle.frontDelts: 0.5, Muscle.triceps: 0.5},
    tempo: (1.8, 0.4, 1.1, 0.5),
    effort: Effort.back,
    box: const Rect.fromLTWH(-96, -150, 158, 156),
    crop: const Rect.fromLTWH(-88, -111, 147, 114),
    tell: 1,
    pose: (p) {
      final load = Pt(
        lerp(-49, -35, ease(p) * 0.6 + p * 0.4),
        lerp(119.4, 73, p),
      );
      return SidePose(
        hip: const Pt(0, 57),
        lean: -90,
        head: 4,
        shadowAt: -18,
        shadow: 62,
        legs: _both(const Leg(Pt(36, _ankle), z: 14)),
        arms: _both(Arm(load, z: 24, upper: lerp(30, 21, sqrt(p)))),
        load: load,
      );
    },
    back: _on<SidePose>((g, q) {
      final pen = g.pen, c = g.colors;
      pen(
        bar(deep(const Pt(-64, 1), -22), deep(const Pt(-64, 104), -22), 5),
        c.frame,
      );
      pen(
        bar(deep(const Pt(-64, 92), -22), deep(const Pt(-57, 96), -22), 3.4),
        c.frame,
      );
      g.barbellFar(q.load);
      pen(bar(const Pt(-68, 2), const Pt(-50, 2), 4), c.frame);
      pen(box(-60, 2, 5, 40, 1), c.frame);
      pen(box(0, 2, 5, 40, 1), c.frame);
      pen(box(-64, 1, 14, 4, 2), c.frame);
      pen(box(-4, 1, 14, 4, 2), c.frame);
    }),
    mid: (g, _) {
      g.pen(box(-78, 36.5, 92, 8, 4), g.colors.pad);
      g.pen(box(-78, 36.5, 92, 3.4, 1.7), g.colors.pad2);
    },
    front: _on<SidePose>((g, q) => g.barbellNear(q.load)),
  ),
  'dumbbell_curl': Lift._(
    hit: const {Muscle.biceps: 1, Muscle.forearms: 0.5},
    tempo: (1, 0.45, 1.7, 0.35),
    effort: Effort.go,
    box: const Rect.fromLTWH(-40, -186, 92, 192),
    crop: const Rect.fromLTWH(-18, -183, 76, 186),
    tell: 0.62,
    pose: (p) {
      final hip = _stand(2, 2), s = _shoulder(hip, 0);
      final elbow = s + dir(180 - lerp(4, 10, p)) * 30;
      final hand = elbow + dir(180 - lerp(14, 142, p)) * 33;
      return SidePose(
        hip: hip,
        lean: 0,
        legs: _both(const Leg(_foot, z: 11)),
        arms: _both(Arm(hand, elbow: elbow)),
        load: hand,
        angle: p,
      );
    },
    midFar: _on<SidePose>((g, q) {
      final (a, k) = _curled(q);
      g.dumbbell(deep(q.load, -17), a, k: k, dim: true);
    }),
    grip: _on<SidePose>((g, q) {
      final (a, k) = _curled(q);
      g.dumbbell(deep(q.load, 17), a, k: k, near: q.angle * 2.2 <= 0.5);
    }),
    front: _on<SidePose>((g, q) {
      if (q.angle * 2.2 <= 0.5) return;
      final (a, k) = _curled(q);
      g.dumbbell(deep(q.load, 17), a, k: k, far: false);
    }),
  ),
  'incline_dumbbell': Lift._(
    hit: const {Muscle.chest: 1, Muscle.frontDelts: 0.5, Muscle.triceps: 0.5},
    tempo: (1.8, 0.35, 1.1, 0.5),
    effort: Effort.back,
    box: const Rect.fromLTWH(-84, -166, 150, 172),
    crop: const Rect.fromLTWH(-78, -130, 140, 134),
    tell: 0.55,
    pose: (p) {
      const hip = Pt(0, 57);
      final s = _shoulder(hip, -55);
      final hand = Pt(lerp(-36, -23, p), lerp(s.y + 62, s.y + 6, p));
      final z = lerp(18, 27, p), upper = 30 - 5.5 * sin(pi * p) - p;
      return SidePose(
        hip: hip,
        lean: -55,
        head: 6,
        shadowAt: -8,
        shadow: 56,
        legs: _both(const Leg(Pt(40, _ankle), z: 15)),
        arms: (Arm(hand, z: z, upper: upper), Arm(hand, z: -z, upper: upper)),
        load: hand,
        angle: z,
      );
    },
    back: (g, _) {
      final pen = g.pen, c = g.colors;
      pen(bar(const Pt(-6, 30), const Pt(-6, 3), 5), c.frame);
      pen(bar(const Pt(-40, 62), const Pt(-26, 3), 5), c.frame);
      pen(box(-40, 1, 58, 4.4, 2.2), c.frame);
    },
    midFar: _on<SidePose>(
      (g, q) =>
          g.dumbbell(deep(q.load, -q.angle), 0, k: 0.9, r: 7.6, dim: true),
    ),
    mid: _on<SidePose>((g, q) {
      final pen = g.pen, c = g.colors;
      pen(bar(_onTorso(q, -2, -17.5), _onTorso(q, 74, -17.5), 8), c.pad);
      pen(bar(_onTorso(q, -2, -20), _onTorso(q, 74, -20), 3), c.pad2);
      pen(box(-10, 35.5, 34, 8, 4), c.pad);
      pen(box(-10, 35.5, 34, 3.2, 1.6), c.pad2);
    }),
    grip: _on<SidePose>(
      (g, q) =>
          g.dumbbell(deep(q.load, q.angle), 0, k: 0.9, r: 7.6, near: false),
    ),
    front: _on<SidePose>(
      (g, q) =>
          g.dumbbell(deep(q.load, q.angle), 0, k: 0.9, r: 7.6, far: false),
    ),
  ),
  'triceps_pushdown': Lift._(
    hit: const {Muscle.triceps: 1, Muscle.forearms: 0.3},
    tempo: (0.9, 0.5, 1.6, 0.35),
    effort: Effort.go,
    box: const Rect.fromLTWH(-38, -214, 126, 220),
    crop: const Rect.fromLTWH(-19, -210, 110, 214),
    tell: 1,
    pose: (p) {
      final hip = _stand(6, 8), s = _shoulder(hip, 12);
      final elbow = s + const Pt(-3, -29.8);
      final hand = elbow + dir(lerp(68, 171, p)) * 33;
      return SidePose(
        hip: hip,
        lean: 12,
        head: -6,
        shadowAt: 20,
        shadow: 50,
        legs: _both(const Leg(_foot, z: 12)),
        arms: _both(Arm(hand, elbow: elbow, z: 12)),
        load: hand,
      );
    },
    back: _on<SidePose>((g, q) {
      final pen = g.pen, c = g.colors;
      const top = Pt(45, 200);
      // The stack rises as the handle goes down.
      final up = max(
        0.0,
        (top - q.load).length - (top - const Pt(38, 122)).length,
      );
      pen(box(62, 2, 5, 204), c.frame);
      pen(box(82, 2, 5, 204), c.frame);
      pen(box(41, 202, 46, 5, 2.5), c.frame);
      pen(box(50, 0, 38, 4), c.frame);
      for (var i = 0; i < 11; i++) {
        final moves = i > 4;
        pen(
          box(65, 6 + i * 6.4 + (moves ? up : 0), 19, 5.6, 1.2),
          moves ? c.gear : c.gear2,
        );
      }
      pen(bar(Pt(74.5, 76 + up), const Pt(74.5, 202), 1.3), c.metal2);
      pen(disc(const Pt(49, 199), 5), c.gear2);
      pen(disc(const Pt(49, 199), 1.8), c.metal);
      pen(bar(top, q.load + const Pt(1, 7), 1.3), c.metal);
    }),
    midFar: _on<SidePose>(
      (g, q) =>
          g.pen(bar(deep(q.load, -24), deep(q.load, 20), 3), g.colors.metal),
    ),
    grip: _on<SidePose>((g, q) {
      g.pen(bar(q.load + const Pt(1, 8), q.load, 2.2), g.colors.metal);
      g.pen(bar(deep(q.load, -6), deep(q.load, 22), 3), g.colors.metal);
    }),
    front: _on<SidePose>(
      (g, q) => g.cylinder(
        deep(q.load, 20),
        -14,
        0.97,
        1.9,
        1.4,
        g.colors.metal,
        g.colors.metal2,
      ),
    ),
  ),
  'leg_press': _legPress,
  'lunge': Lift._(
    hit: const {Muscle.quads: 1, Muscle.glutes: 1, Muscle.hamstrings: 0.4},
    tempo: (1.8, 0.3, 1.4, 0.55),
    effort: Effort.back,
    box: const Rect.fromLTWH(-32, -186, 150, 192),
    crop: const Rect.fromLTWH(1, -142, 107, 145),
    tell: 1,
    pose: (p) {
      final hip = Pt(
        widthAt(const [(0, 1, 0), (0.55, 33, 0), (1, 43.5, 0)], p),
        widthAt(const [(0, 94.6, 0), (0.55, 78, 0), (1, 54, 0)], p),
      );
      final u = clamp01(p / 0.55),
          heel = lerp(0, 60, clamp01((p - 0.12) / 0.88));
      final hand = _shoulder(hip, 4) + const Pt(1, -62.4);
      return SidePose(
        hip: hip,
        lean: 4,
        shadowAt: 2 + 42 * p,
        shadow: lerp(32, 66, p),
        legs: (
          Leg(
            Pt(84 * ease(u), _ankle + 12 * sin(pi * u)),
            heel: -14 * sin(pi * u),
            z: 8,
          ),
          Leg(_onToes(11, heel), heel: heel, toe: heel, z: -8),
        ),
        arms: _both(Arm(hand, z: 23)),
        load: hand,
      );
    },
    midFar: _on<SidePose>(
      (g, q) => g.dumbbell(deep(q.load, -21), 0, dim: true),
    ),
    grip: _on<SidePose>((g, q) => g.dumbbell(deep(q.load, 23), 0)),
  ),
  'leg_curl': Lift._(
    hit: const {Muscle.hamstrings: 1, Muscle.calves: 0.4},
    tempo: (1, 0.45, 1.8, 0.35),
    effort: Effort.go,
    box: const Rect.fromLTWH(-100, -128, 192, 134),
    crop: const Rect.fromLTWH(-72, -121, 162, 124),
    tell: 0.8,
    pose: (p) {
      const knee = Pt(-43.9, 65);
      final shin = -93 + 112 * p, foot = knee + dir(shin) * 43;
      return SidePose(
        hip: const Pt(0, 67),
        lean: 88,
        head: -8,
        shadowAt: 6,
        shadow: 74,
        legs: _both(Leg(foot, heel: shin - 168, z: 9)),
        arms: _both(const Arm(Pt(70, 38), z: 17, upper: 27)),
        load: foot,
        knee: knee,
        angle: shin,
      );
    },
    back: _on<SidePose>((g, q) {
      final pen = g.pen, c = g.colors;
      final roll = q.load - dir(q.angle).front * 9.2;
      final hinge = q.knee - const Pt(0, 3);
      for (final (a, b) in const [
        (Pt(-30, 3), Pt(72, 3)),
        (Pt(-24, 3), Pt(-24, 46)),
        (Pt(48, 3), Pt(48, 46)),
        (Pt(-50, 54), Pt(-24, 44)),
      ]) {
        pen(bar(a, b, 5), c.frame);
      }
      pen(bar(const Pt(70, 24), const Pt(48, 20), 4), c.frame);
      pen(bar(const Pt(70, 24), const Pt(70, 42), 3), c.metal);
      pen(disc(deep(hinge, -14), 5), c.frame);
      pen(
        bar(deep(hinge, -14), deep(roll - dir(q.angle) * 2, -14), 4),
        c.frame,
      );
      g.cylinder(deep(roll, -2), -14, 0.97, 5, 4, c.pad, c.pad2);
    }),
    mid: (g, _) {
      g.pen(box(-38, 46.5, 106, 8, 4), g.colors.pad);
      g.pen(box(-38, 46.5, 106, 3.2, 1.6), g.colors.pad2);
    },
    front: _on<SidePose>((g, q) {
      final roll = q.load - dir(q.angle).front * 9.2;
      final c = g.colors;
      g.cylinder(deep(roll, 20), -14, 0.97, 5, 5.6, c.pad, c.pad2, 1.8);
    }),
  ),
  'calf_raise': Lift._(
    hit: const {Muscle.calves: 1},
    tempo: (0.9, 0.6, 1.7, 0.4),
    effort: Effort.go,
    box: const Rect.fromLTWH(-42, -204, 112, 210),
    crop: const Rect.fromLTWH(-8, -200, 60, 203),
    tell: 1,
    pose: (p) {
      final a = lerp(-17, 36, p), foot = _onToes(11, a) + const Pt(0, 12);
      final hip = foot + dir(lerp(9, 3, p)) * 43 + dir(lerp(0, 2, p)) * 44;
      final hand = _shoulder(hip, 1) + const Pt(1, -62.4);
      return SidePose(
        hip: hip,
        lean: 1,
        shadowAt: 10,
        shadow: 46,
        legs: _both(Leg(foot, heel: a, toe: a, z: 9)),
        arms: _both(Arm(hand, z: 21)),
        load: hand,
      );
    },
    back: (g, _) {
      g.pen(box(7, 0, 42, 12.2), g.colors.gear2);
      g.pen(box(2, 0, 42, 11.4), g.colors.gear);
    },
    midFar: _on<SidePose>(
      (g, q) => g.dumbbell(deep(q.load, -21), 0, dim: true),
    ),
    grip: _on<SidePose>((g, q) => g.dumbbell(deep(q.load, 21), 0)),
  ),
  'plank': Lift._(
    hit: const {
      Muscle.abs: 1,
      Muscle.obliques: 0.5,
      Muscle.frontDelts: 0.4,
      Muscle.glutes: 0.4,
      Muscle.quads: 0.4,
    },
    tempo: (1.1, 5, 1.2, 0.6),
    effort: Effort.hold,
    box: const Rect.fromLTWH(-156, -74, 200, 80),
    crop: const Rect.fromLTWH(-146, -55, 188, 60),
    tell: 1,
    pose: (p) {
      // From lying on the elbows to one straight line.
      final a = _onToes(-139, 80);
      final y = lerp(14, a.y + 87 * 22 / 137, p);
      final hip = Pt(a.x + sqrt(87 * 87 - (y - a.y) * (y - a.y)), y);
      final s = Pt(hip.x + sqrt(50 * 50 - (35 - y) * (35 - y)), 35);
      final u = (s - hip).unit;
      return SidePose(
        hip: hip,
        lean: 90 - atan2(u.y, u.x) / rad,
        head: lerp(-4, -6, p),
        shadowAt: -62,
        shadow: 92,
        legs: _both(Leg(a, heel: 80, toe: 80, z: 8)),
        arms: _both(const Arm(Pt(33, 4.6), elbow: Pt(0, 5), z: 17)),
      );
    },
  ),
  'push_up': Lift._(
    hit: const {
      Muscle.chest: 1,
      Muscle.triceps: 0.5,
      Muscle.frontDelts: 0.5,
      Muscle.abs: 0.4,
    },
    tempo: (1.7, 0.3, 1, 0.45),
    effort: Effort.back,
    box: const Rect.fromLTWH(-156, -92, 200, 98),
    crop: const Rect.fromLTWH(-149, -80, 184, 84),
    tell: 0.1,
    pose: (p) {
      final b = lerp(19.4, 3, p), a = _onToes(-139, 90 - b);
      return SidePose(
        hip: a + Pt(cos(b * rad), sin(b * rad)) * 87,
        lean: 90 - b,
        head: -8,
        shadowAt: -62,
        shadow: 92,
        legs: _both(Leg(a, heel: 90 - b, toe: 90 - b, z: 8)),
        arms: _both(
          Arm(
            const Pt(-4.5, 3),
            flat: true,
            fore: 26,
            upper: lerp(30, 21.5, sqrt(p)),
            z: 22,
          ),
        ),
      );
    },
  ),
  'overhead_press': Lift._(
    hit: const {
      Muscle.frontDelts: 1,
      Muscle.sideDelts: 1,
      Muscle.triceps: 0.5,
      Muscle.traps: 0.4,
    },
    tempo: (1.1, 0.45, 1.8, 0.4),
    effort: Effort.go,
    box: const Rect.fromLTWH(-88, -242, 176, 248),
    crop: const Rect.fromLTWH(-81, -199, 162, 203),
    tell: 0.45,
    pose: (p) {
      final s = Pt(lerp(20, 17.5, p), lerp(145, 150, p));
      final elbow =
          s + dir(lerp(166, 11, p)) * (lerp(28.5, 30, p) - 7 * sin(pi * p));
      final reach = elbow.x - 25.5;
      return FrontPose(
        hipY: 95,
        shoulder: s,
        elbow: elbow,
        grip: Pt(25.5, elbow.y + sqrt(33 * 33 - reach * reach)),
        knee: const Pt(11, 51.5),
        ankle: const Pt(12.5, 8),
      );
    },
    front: _on<FrontPose>((g, q) => g.barbellWide(q.grip.y, 78)),
  ),
  'pull_up': Lift._(
    fromBehind: true,
    hit: const {
      Muscle.lats: 1,
      Muscle.traps: 0.6,
      Muscle.rearDelts: 0.5,
      Muscle.biceps: 0.4,
      Muscle.forearms: 0.4,
    },
    tempo: (1.1, 0.45, 2, 0.5),
    effort: Effort.go,
    box: const Rect.fromLTWH(-66, -256, 132, 260),
    crop: const Rect.fromLTWH(-67, -254, 135, 206),
    tell: 1,
    pose: (p) {
      const hand = Pt(35, 226);
      final y = lerp(226 - 60.5 - 55, 226 - 12 - 50, p);
      final s = Pt(lerp(17.5, 20.5, p), y + lerp(55, 50.5, p));
      return FrontPose(
        hipY: y,
        shoulder: s,
        elbow: joint(s, hand, 30, 33, -1),
        grip: hand,
        knee: Pt(9, y - 43.6),
        ankle: Pt(7.5, y - 86),
        head: lerp(1, 2, p),
        hangs: true,
      );
    },
    back: (g, _) {
      for (final x in const [-58.0, 54.0]) {
        g.pen(box(x, 0, 4.6, 228), g.colors.frame);
      }
      for (final x in const [-64.0, 48.0]) {
        g.pen(box(x, 0, 16.6, 4), g.colors.frame);
      }
      g.pen(box(-60, 224.4, 120, 3.4, 1.7), g.colors.metal);
    },
  ),
  'lat_pulldown': Lift._(
    fromBehind: true,
    hit: const {
      Muscle.lats: 1,
      Muscle.traps: 0.6,
      Muscle.rearDelts: 0.5,
      Muscle.biceps: 0.4,
      Muscle.forearms: 0.3,
    },
    tempo: (1.1, 0.45, 1.9, 0.4),
    effort: Effort.go,
    box: const Rect.fromLTWH(-66, -226, 132, 232),
    crop: const Rect.fromLTWH(-54, -179, 108, 184),
    tell: 0.75,
    pose: (p) {
      const y = 52.0;
      final s = Pt(lerp(17.5, 20.5, p), y + lerp(55, 50, p));
      final hand = Pt(36, lerp(s.y + 59.4, 107, p));
      return FrontPose(
        hipY: y,
        shoulder: s,
        elbow: joint(s, hand, 30, 33, -1),
        grip: hand,
        shadow: 40,
        head: lerp(1, 2, p),
      );
    },
    back: _on<FrontPose>(_pulldown(38)),
    seat: _pulldownSeat,
  ),
  'lateral_raise': Lift._(
    hit: const {Muscle.sideDelts: 1, Muscle.frontDelts: 0.4, Muscle.traps: 0.4},
    tempo: (1, 0.4, 1.9, 0.35),
    effort: Effort.go,
    box: const Rect.fromLTWH(-98, -186, 196, 192),
    crop: const Rect.fromLTWH(-101, -183, 203, 186),
    tell: 1,
    pose: (p) {
      final a = lerp(12, 86, p), s = Pt(20, 145 + 1.5 * p);
      final elbow = s + dir(180 - a) * 30;
      return FrontPose(
        hipY: 95,
        shoulder: s,
        elbow: elbow,
        grip: elbow + dir(180 - a + lerp(8, 12, p)) * 33,
        knee: const Pt(11, 51.5),
        ankle: const Pt(12.5, 8),
      );
    },
    front: _on<FrontPose>((g, q) {
      for (final s in const [1, -1]) {
        g.dumbbell(
          Pt(q.grip.x * s, q.grip.y),
          -14,
          k: 0.93,
          r: 6.6,
          near: false,
        );
      }
    }),
    over: _on<FrontPose>((g, q) {
      for (final s in const [1, -1]) {
        g.dumbbell(
          Pt(q.grip.x * s, q.grip.y),
          -14,
          k: 0.93,
          r: 6.6,
          far: false,
        );
      }
    }),
  ),
  ..._legLifts,
  ..._pushLifts,
  ..._pullLifts,
  ..._coreLifts,
};
