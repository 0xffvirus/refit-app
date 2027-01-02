part of 'lifts.dart';

// What most lifts are made of: a few stills that the figure moves between, and
// the equipment around it.

const _chest = Muscle.chest, _front = Muscle.frontDelts;
const _sides = Muscle.sideDelts, _rear = Muscle.rearDelts;
const _biceps = Muscle.biceps, _triceps = Muscle.triceps;
const _forearms = Muscle.forearms, _abs = Muscle.abs;
const _obliques = Muscle.obliques, _traps = Muscle.traps;
const _lats = Muscle.lats, _lower = Muscle.lowerBack;
const _glutes = Muscle.glutes, _quads = Muscle.quads;
const _hams = Muscle.hamstrings, _calves = Muscle.calves;

typedef _Hit = Map<Muscle, double>;
typedef _Tempo = (double, double, double, double);

const _lifting = (1.1, 0.4, 1.7, 0.4), _lowering = (1.8, 0.35, 1.1, 0.5);
const _holding = (1.0, 5.0, 1.2, 0.6);

// ── Stills ──

/// A leg in a still: an ankle in its place, or the way its two bones point.
class _Leg {
  final Pt? at;
  final double thigh, shin, point, heel, toe, upper;
  final double? z;

  const _Leg(Pt this.at, {this.heel = 0, this.toe = 0, this.z})
    : thigh = 180,
      shin = 180,
      point = 0,
      upper = 44;

  /// [point] stretches the foot. A thigh that comes towards you is shorter.
  const _Leg.turned(
    this.thigh,
    this.shin, {
    this.point = 0,
    this.z,
    this.upper = 44,
  }) : at = null,
       heel = 0,
       toe = 0;

  Leg from(Pt hip) {
    if (at case final ankle?) return Leg(ankle, heel: heel, toe: toe, z: z);
    final knee = hip + dir(thigh) * upper;
    return Leg(
      knee + dir(shin) * 43,
      heel: shin - 180 + point,
      z: z,
      knee: knee,
    );
  }

  static Leg mix(_Leg a, _Leg b, double t, Pt from, Pt to, Pt hip) {
    double? z() =>
        a.z == null && b.z == null ? null : lerp(a.z ?? 9, b.z ?? 9, t);
    if (a.at == null && b.at == null) {
      return _Leg.turned(
        lerp(a.thigh, b.thigh, t),
        lerp(a.shin, b.shin, t),
        point: lerp(a.point, b.point, t),
        upper: lerp(a.upper, b.upper, t),
        z: z(),
      ).from(hip);
    }
    final x = a.from(from), y = b.from(to);
    return Leg(
      Pt.mix(x.ankle, y.ankle, t),
      heel: lerp(x.heel, y.heel, t),
      toe: lerp(x.toe, y.toe, t),
      z: z(),
    );
  }
}

/// An arm in a still: a hand in its place, or the way its two bones point.
class _Arm {
  final Pt? at;
  final double upperWay, foreWay, upper, fore, side;
  final double? z;
  final bool flat;

  const _Arm(
    Pt this.at, {
    this.side = -1,
    this.upper = 30,
    this.fore = 33,
    this.z,
    this.flat = false,
  }) : upperWay = 180,
       foreWay = 180;

  const _Arm.turned(
    this.upperWay,
    this.foreWay, {
    this.upper = 30,
    this.fore = 33,
    this.z,
  }) : at = null,
       side = -1,
       flat = false;

  Pt grip(Pt s) => at ?? s + dir(upperWay) * upper + dir(foreWay) * fore;

  Arm from(Pt s) => at == null
      ? Arm(grip(s), elbow: s + dir(upperWay) * upper, z: z)
      : Arm(at!, side: side, upper: upper, fore: fore, z: z, flat: flat);

  static Arm mix(_Arm a, _Arm b, double t, Pt from, Pt to, Pt s) {
    final z = a.z == null && b.z == null ? null : lerp(a.z ?? 17, b.z ?? 17, t);
    final upper = lerp(a.upper, b.upper, t), fore = lerp(a.fore, b.fore, t);
    if (a.at == null && b.at == null) {
      return _Arm.turned(
        lerp(a.upperWay, b.upperWay, t),
        lerp(a.foreWay, b.foreWay, t),
        upper: upper,
        fore: fore,
        z: z,
      ).from(s);
    }
    return _Arm(
      Pt.mix(a.grip(from), b.grip(to), t),
      side: lerp(a.side, b.side, t),
      upper: upper,
      fore: fore,
      z: z,
      flat: a.flat && b.flat,
    ).from(s);
  }
}

/// One moment the figure moves through, seen from the side.
class _Still {
  final double t;
  final Pt hip;
  final double lean, head;
  final _Leg leg;
  final _Arm arm;

  /// The far ones, when they do something else.
  final _Leg? leg2;
  final _Arm? arm2;

  const _Still(
    this.t,
    this.hip,
    this.lean, {
    this.head = 0,
    this.leg = const _Leg(_foot),
    this.leg2,
    required this.arm,
    this.arm2,
  });

  Pt get shoulder => _shoulder(hip, lean);
}

Arm _farArm(Arm a) => Arm(
  a.grip,
  elbow: a.elbow,
  upper: a.upper,
  fore: a.fore,
  side: a.side,
  flat: a.flat,
  shift: a.shift,
  z: a.z == null ? null : -a.z!,
);

Leg _farLeg(Leg a) => Leg(
  a.ankle,
  heel: a.heel,
  toe: a.toe,
  knee: a.knee,
  z: a.z == null ? null : -a.z!,
);

/// A shadow under what is close to the floor.
(double, double) _shade(Pt hip, Pt s, Iterable<Leg> legs, Iterable<Arm> arms) {
  final low = [
    for (final l in legs) ...[l.ankle.x - 8, l.ankle.x + 20],
    if (hip.y < 70) ...[hip.x - 14, hip.x + 10],
    if (s.y < 70) s.x,
    for (final a in arms)
      if (a.grip.y < 20) a.grip.x,
  ];
  final from = low.reduce(min), to = low.reduce(max);
  return ((from + to) / 2, max(30, (to - from) / 2 + 8));
}

/// A pose from its parts; the far limbs do what the near ones do.
SidePose _pose(
  double p,
  Pt hip,
  double lean, {
  double head = 0,
  Leg leg = const Leg(_foot),
  Leg? leg2,
  required Arm arm,
  Arm? arm2,
  Pt? load,
}) {
  final legs = (leg, leg2 ?? _farLeg(leg));
  final arms = (arm, arm2 ?? _farArm(arm));
  final (at, wide) = _shade(
    hip,
    _shoulder(hip, lean),
    [legs.$1, legs.$2],
    [arms.$1, arms.$2],
  );
  return SidePose(
    hip: hip,
    lean: lean,
    head: head,
    legs: legs,
    arms: arms,
    load: load ?? arm.grip,
    angle: p,
    shadowAt: at,
    shadow: wide,
  );
}

SidePose Function(double) _film(List<_Still> stills) => (p) {
  var i = 0;
  while (i < stills.length - 2 && p > stills[i + 1].t) {
    i++;
  }
  final a = stills[i], b = stills[i + 1];
  final t = clamp01((p - a.t) / (b.t - a.t));
  final hip = Pt.mix(a.hip, b.hip, t), lean = lerp(a.lean, b.lean, t);
  final s = _shoulder(hip, lean);
  final from = a.shoulder, to = b.shoulder;
  final leg2 = a.leg2 == null && b.leg2 == null
      ? null
      : _Leg.mix(a.leg2 ?? a.leg, b.leg2 ?? b.leg, t, a.hip, b.hip, hip);
  final arm2 = a.arm2 == null && b.arm2 == null
      ? null
      : _Arm.mix(a.arm2 ?? a.arm, b.arm2 ?? b.arm, t, from, to, s);
  return _pose(
    p,
    hip,
    lean,
    head: lerp(a.head, b.head, t),
    leg: _Leg.mix(a.leg, b.leg, t, a.hip, b.hip, hip),
    leg2: leg2 == null || leg2.z == null ? leg2 : _farLeg(leg2),
    arm: _Arm.mix(a.arm, b.arm, t, from, to, s),
    arm2: arm2 == null || arm2.z == null ? arm2 : _farArm(arm2),
  );
};

/// One side of the figure from the front. The arm is turned by how it points:
/// 180 is down and 90 is out to the side.
class _Half {
  final _Arm arm;
  final Pt? knee, ankle;

  const _Half(this.arm, [this.knee, this.ankle]);

  FrontPose at(FrontPose like, double t, _Half to, Pt s) {
    final a = _Arm.mix(arm, to.arm, t, s, s, s);
    return FrontPose(
      hipY: like.hipY,
      shoulder: s,
      elbow: a.elbow ?? joint(s, a.grip, a.upper!, a.fore!, a.side),
      grip: a.grip,
      knee: knee == null ? null : Pt.mix(knee!, to.knee!, t),
      ankle: ankle == null ? null : Pt.mix(ankle!, to.ankle!, t),
    );
  }
}

const _kneeFront = Pt(11, 51.5), _ankleFront = Pt(12.5, 8);

/// One moment the figure moves through, seen from the front or the back.
class _Face {
  final double t, hipY, tilt, shift, rise, roll, head;
  final Pt shoulder;
  final _Half right;
  final _Half? left;

  const _Face(
    this.t, {
    this.hipY = 95,
    this.shoulder = const Pt(20, 50),
    this.tilt = 0,
    this.shift = 0,
    this.rise = 0,
    this.roll = 0,
    this.head = 0,
    required this.right,
    this.left,
  });

  /// Standing on straight legs.
  _Face.stand(
    this.t,
    _Arm arm, {
    this.shoulder = const Pt(20, 50),
    this.tilt = 0,
    this.head = 0,
    _Arm? arm2,
  }) : hipY = 95,
       shift = 0,
       rise = 0,
       roll = 0,
       right = _Half(arm, _kneeFront, _ankleFront),
       left = arm2 == null ? null : _Half(arm2, _kneeFront, _ankleFront);

  /// Sitting with the knees towards you.
  _Face.sit(
    this.t,
    _Arm arm, {
    this.shoulder = const Pt(20, 50),
    this.tilt = 0,
    this.head = 0,
    _Arm? arm2,
  }) : hipY = 57,
       shift = 0,
       rise = 0,
       roll = 0,
       right = _Half(arm, _kneeSat, _ankleSat),
       left = arm2 == null ? null : _Half(arm2, _kneeSat, _ankleSat);
}

const _kneeSat = Pt(16, 47), _ankleSat = Pt(17, 8);

FrontPose Function(double) _faces(List<_Face> faces, {bool hangs = false}) =>
    (p) {
      var i = 0;
      while (i < faces.length - 2 && p > faces[i + 1].t) {
        i++;
      }
      final a = faces[i], b = faces[i + 1];
      final t = clamp01((p - a.t) / (b.t - a.t));
      final y = lerp(a.hipY, b.hipY, t);
      final s = Pt.mix(a.shoulder, b.shoulder, t) + Pt(0, y);
      final like = FrontPose(hipY: y, shoulder: s, elbow: s, grip: s);
      final right = a.right.at(like, t, b.right, s);
      final left = a.left == null && b.left == null
          ? null
          : (a.left ?? a.right).at(like, t, b.left ?? b.right, s);
      final feet = [
        right.ankle?.x ?? 20,
        left?.ankle?.x ?? right.ankle?.x ?? 20,
      ];
      return FrontPose(
        hipY: y,
        shoulder: s,
        elbow: right.elbow,
        grip: right.grip,
        knee: right.knee,
        ankle: right.ankle,
        left: left,
        tilt: lerp(a.tilt, b.tilt, t),
        shift: lerp(a.shift, b.shift, t),
        rise: lerp(a.rise, b.rise, t),
        roll: lerp(a.roll, b.roll, t),
        head: lerp(a.head, b.head, t),
        hangs: hangs,
        angle: p,
        shadow: a.roll.abs() > 45 ? 76 : max(34, feet.reduce(max) + 14),
      );
    };

// ── How much room it takes ──

Rect _around(Iterable<Pt> points) {
  var r = Rect.fromCircle(center: points.first.at, radius: 1);
  for (final p in points) {
    r = r.expandToInclude(Rect.fromCircle(center: p.at, radius: 1));
  }
  return r;
}

List<Pt> _round(Pt c, double r) => [c + Pt(r, r), c - Pt(r, r)];

List<Pt> _bodyOf(Pose pose) {
  switch (pose) {
    case final SidePose q:
      final up = dir(q.lean + q.head);
      return [
        ..._round(q.hip, 13),
        ..._round(q.shoulder, 12),
        ..._round(q.shoulder + up * 22, 13),
        for (final l in [q.legs.$1, q.legs.$2]) ...[
          ..._round(l.ankle, 7),
          l.ankle + const Pt(21, -6).turned(l.heel),
          ..._round(l.knee ?? joint(q.hip, l.ankle, 44, 43, 1), 8),
        ],
        for (final far in const [false, true]) ...[
          ..._round(q.hand(far), 5),
          ..._round(q.elbow(far), 6),
        ],
      ];
    case final FrontPose q:
      return [
        for (final s in const [1.0, -1.0]) ...[
          ..._round(q.world(Pt(0, q.hipY + 72 + q.head), top: true), 13),
          ..._round(q.hand(s), 5),
          ..._round(q.world((q.half(s).elbow).flip(s), top: true), 6),
          if (q.half(s).knee case final k?) ..._round(q.world(k.flip(s)), 8),
          if (q.half(s).ankle case final a?) ..._round(q.world(a.flip(s)), 8),
        ],
      ];
  }
}

/// Equipment, and the room it takes: [held] is always in the picture, [stands]
/// only in the large one.
class _Kit<P extends Pose> {
  final LiftPaint<P>? back, midFar, mid, seat, grip, front, over;
  final List<Pt> Function(P q)? held;
  final List<Pt> stands;

  const _Kit({
    this.back,
    this.midFar,
    this.mid,
    this.seat,
    this.grip,
    this.front,
    this.over,
    this.held,
    this.stands = const [],
  });
}

LiftPaint<Pose>? _all<P extends Pose>(Iterable<LiftPaint<P>?> paints) {
  final all = paints.nonNulls.toList();
  if (all.isEmpty) return null;
  return (g, q) {
    for (final paint in all) {
      paint(g, q as P);
    }
  };
}

Lift _lift<P extends Pose>(
  _Hit hit,
  P Function(double p) pose, {
  List<_Kit<P>> kit = const [],
  Effort effort = Effort.go,
  _Tempo? tempo,
  double tell = 1,
  bool behind = false,
}) {
  List<Pt> held(double p) {
    final q = pose(p);
    return [..._bodyOf(q), for (final k in kit) ...?k.held?.call(q)];
  }

  return Lift._(
    hit: hit,
    tempo:
        tempo ??
        switch (effort) {
          Effort.go => _lifting,
          Effort.back => _lowering,
          Effort.hold => _holding,
        },
    effort: effort,
    box: _around([
      const Pt(0, -4),
      for (final p in const [0.0, 0.25, 0.5, 0.75, 1.0]) ...held(p),
      for (final k in kit) ...k.stands,
    ]).inflate(2),
    crop: _around(held(tell)).inflate(2),
    tell: tell,
    fromBehind: behind,
    pose: pose,
    back: _all([for (final k in kit) k.back]),
    midFar: _all([for (final k in kit) k.midFar]),
    mid: _all([for (final k in kit) k.mid]),
    seat: _all([for (final k in kit) k.seat]),
    grip: _all([for (final k in kit) k.grip]),
    front: _all([for (final k in kit) k.front]),
    over: _all([for (final k in kit) k.over]),
  );
}

typedef _SideKit = _Kit<SidePose>;
typedef _FaceKit = _Kit<FrontPose>;

// ── What is held, from the side ──

_SideKit _bar([double k = 1]) => _Kit(
  back: (g, q) => g.barbellFar(q.load, k),
  front: (g, q) => g.barbellNear(q.load, k),
  held: (q) => _round(deep(q.load, -66), 23 * k),
);

/// A bar on rails.
_SideKit _smith(double x, [double k = 0.9]) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(box(x - 2, 0, 4, 206), c.frame);
    pen(box(x - 16, 0, 32, 4), c.frame);
    pen(box(x - 16, 203, 32, 4), c.frame);
    pen(box(x - 4, q.load.y - 6, 8, 12), c.metal2);
    g.barbellFar(q.load, k);
  },
  front: (g, q) => g.barbellNear(q.load, k),
  held: (q) => _round(deep(q.load, -66), 23 * k),
  stands: [Pt(x - 16, 0), Pt(x + 16, 207)],
);

(double, double) _held(SidePose q, bool far, bool across) {
  if (across) return (0, 0.9);
  final f = (q.hand(far) - q.elbow(far)).unit.front;
  return (atan2(f.y, f.x) / rad, 0.12);
}

/// A dumbbell in each hand, or only in the near one. [across] is for palms
/// that look up, down or forward: then its end is towards you.
_SideKit _bells({bool across = false, bool both = true}) => _Kit(
  midFar: !both
      ? null
      : (g, q) {
          final (a, k) = _held(q, true, across);
          g.dumbbell(q.hand(true), a, k: k, dim: true);
        },
  grip: (g, q) {
    final (a, k) = _held(q, false, across);
    g.dumbbell(q.hand(false), a, k: k, near: !across);
  },
  front: !across
      ? null
      : (g, q) => g.dumbbell(q.hand(false), 0, k: 0.9, far: false),
  held: (q) => _round(q.hand(false), across ? 8 : 13),
);

/// One dumbbell that both hands hold by its end.
_SideKit _oneBell([double angle = 90]) => _Kit(
  grip: (g, q) => g.dumbbell(q.load, angle),
  held: (q) => _round(q.load, 13),
);

/// A kettlebell in each hand, in the near one, or in both hands together. It
/// hangs [way], or goes on where the forearm points.
_SideKit _kettle({double? way, bool both = false, bool one = true}) {
  double at(SidePose q, bool far) {
    if (way != null) return way;
    final d = q.hand(far) - q.elbow(far);
    return atan2(d.x, d.y) / rad;
  }

  return _Kit(
    midFar: !both
        ? null
        : (g, q) => g.kettlebell(q.hand(true), at(q, true), dim: true),
    grip: (g, q) => g.kettlebell(
      one && !both ? q.hand(false) : q.hand(false),
      at(q, false),
    ),
    held: (q) => _round(q.hand(false) + dir(at(q, false)) * 12, 11),
  );
}

/// A plate between the hands.
_SideKit _disc([double r = 15, double out = 8]) => _Kit(
  midFar: (g, q) {
    final d = (q.hand(false) - q.elbow(false)).unit;
    g.plate(q.load + d * out, r);
  },
  held: (q) {
    final d = (q.hand(false) - q.elbow(false)).unit;
    return _round(q.load + d * out, r);
  },
);

/// A plate that lies on the body.
_SideKit _ballast(double up, double ahead, [double r = 15]) => _Kit(
  mid: (g, q) => g.plate(_onTorso(q, up, ahead), r),
  held: (q) => _round(_onTorso(q, up, ahead), r),
);

_SideKit _ball([double r = 12]) => _Kit(
  midFar: (g, q) {
    final d = (q.hand(false) - q.elbow(false)).unit;
    final at = q.load + d * (r - 3);
    g.pen(disc(at, r), g.colors.gear);
    g.pen(disc(at + const Pt(-2, 2), r * 0.62), g.colors.gear2);
  },
  held: (q) => _round(q.load, r * 2),
);

// ── Cables, bands and straps ──

enum _End { bar, rope, handle }

/// The tower of a cable machine at [x] with its plates up by [up].
void _tower(Gear g, double x, double side, double up, [double high = 204]) {
  final pen = g.pen, c = g.colors;
  double at(double off, double w) => side > 0 ? x + off : x - off - w;
  pen(box(at(0, 5), 2, 5, high), c.frame);
  pen(box(at(20, 5), 2, 5, high), c.frame);
  pen(box(at(-12, 38), 0, 38, 4), c.frame);
  for (var i = 0; i < 11; i++) {
    final moves = i > 4;
    pen(
      box(at(3, 19), 6 + i * 6.4 + (moves ? up : 0), 19, 5.6, 1.2),
      moves ? c.gear : c.gear2,
    );
  }
  pen(bar(Pt(at(11.5, 1), 76 + up), Pt(at(11.5, 1), high), 1.3), c.metal2);
}

/// A cable from [pulley] to the hands, with its tower in front of the figure,
/// or behind it when [side] is -1.
_SideKit _cable(
  Pt pulley, {
  double side = 1,
  _End end = _End.bar,
  Pt Function(SidePose q)? to,
  double away = 17,
  double slack = 0,
}) {
  final x = pulley.x + side * away;
  Pt tip(SidePose q) =>
      to?.call(q) ?? (end == _End.handle ? q.hand(false) : q.load);
  return _Kit(
    back: (g, q) {
      final pen = g.pen, c = g.colors;
      final t = tip(q), way = (pulley - t).unit;
      _tower(
        g,
        x,
        side,
        (slack + (pulley - t).length * 0.55 - 20).clamp(0, 70).toDouble(),
      );
      pen(box(min(pulley.x - 2, x), pulley.y + 2, away + 6, 5, 2.5), c.frame);
      if (side < 0) {
        pen(box(x - 4, pulley.y + 2, away + 8, 5, 2.5), c.frame);
      }
      pen(disc(pulley + Pt(3 * side, -1), 5), c.gear2);
      pen(disc(pulley + Pt(3 * side, -1), 1.8), c.metal);
      pen(bar(pulley, t + way * (end == _End.rope ? 11 : 6), 1.4), c.metal);
    },
    midFar: switch (end) {
      _End.bar => (g, q) => g.pen(
        bar(deep(q.load, -24), deep(q.load, 20), 3),
        g.colors.metal,
      ),
      _End.rope => (g, q) {
        final yoke = q.load + (pulley - q.load).unit * 11;
        g.pen(bar(yoke, q.hand(true), 2.8), g.colors.metal2);
      },
      _End.handle => null,
    },
    grip: switch (end) {
      _End.bar => (g, q) {
        final way = (pulley - q.load).unit;
        g.pen(bar(q.load + way * 7, q.load, 2.2), g.colors.metal);
        g.pen(bar(deep(q.load, -6), deep(q.load, 22), 3), g.colors.metal);
      },
      _End.rope => (g, q) {
        final yoke = q.load + (pulley - q.load).unit * 11;
        final h = q.hand(false);
        g.pen(bar(yoke, h + (h - yoke).unit * 6, 2.8), g.colors.metal);
      },
      _End.handle => (g, q) {
        final t = tip(q), way = (pulley - t).unit;
        g.pen(bar(t + way * 7, t, 2.2), g.colors.metal);
      },
    },
    stands: [Pt(x + side * 27, 0), Pt(x, 208)],
  );
}

/// A rubber band from [anchor] to the hands, or to [to].
_SideKit _band(Pt anchor, {Pt Function(SidePose q)? to}) => _Kit(
  back: (g, q) =>
      g.pen(bar(anchor, to?.call(q) ?? q.hand(true), 2.4), g.colors.gear2),
  grip: (g, q) =>
      g.pen(bar(anchor, to?.call(q) ?? q.hand(false), 2.8), g.colors.gear),
  stands: [anchor],
);

/// Something a band is tied to.
_SideKit _post(double x, [double high = 200]) => _Kit(
  back: (g, _) {
    g.pen(box(x - 2.5, 0, 5, high), g.colors.frame);
    g.pen(box(x - 12, 0, 24, 4), g.colors.frame);
  },
  stands: [Pt(x - 12, 0), Pt(x + 12, high)],
);

/// Straps that hang from [anchor], with a handle or a ring in each hand.
_SideKit _straps(Pt anchor, {bool rings = false, bool feet = false}) => _Kit(
  back: (g, q) {
    final end = feet ? q.legs.$2.ankle - const Pt(0, 4) : q.hand(true);
    if (rings) g.ring(end);
    g.pen(bar(deep(anchor, -17), end, 2), g.colors.metal2);
  },
  grip: (g, q) {
    final end = feet ? q.legs.$1.ankle - const Pt(0, 4) : q.hand(false);
    if (rings) g.ring(end);
    g.pen(bar(deep(anchor, feet ? -9 : 17), end, 2), g.colors.metal);
  },
  stands: [anchor],
);

// ── What is stood, sat or lain on ──

_SideKit _bench({double from = -78, double to = 14, double top = 44.5}) => _Kit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    for (final x in [from + 18, to - 14]) {
      pen(box(x, 2, 5, top - 5, 1), c.frame);
      pen(box(x - 4, 1, 14, 4, 2), c.frame);
    }
  },
  mid: (g, _) {
    g.pen(box(from, top - 8, to - from, 8, 4), g.colors.pad);
    g.pen(box(from, top - 8, to - from, 3.4, 1.7), g.colors.pad2);
  },
  stands: [Pt(from, top), Pt(to, 0)],
);

/// A seat under the hips, with a rest for the back that is [high].
_SideKit _seat({double high = 74, double wide = 34}) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors, h = q.hip;
    pen(bar(Pt(h.x + 4, h.y - 22), Pt(h.x + 4, 3), 5), c.frame);
    pen(box(h.x - 26, 1, 52, 4.4, 2.2), c.frame);
    if (high > 0) {
      final top = _onTorso(q, high * 0.6, -19);
      pen(bar(top, Pt(h.x - 20, 3), 4.4), c.frame);
    }
  },
  mid: (g, q) {
    final pen = g.pen, c = g.colors, h = q.hip;
    if (high > 0) {
      pen(bar(_onTorso(q, -2, -17.5), _onTorso(q, high, -17.5), 8), c.pad);
      pen(bar(_onTorso(q, -2, -20), _onTorso(q, high, -20), 3), c.pad2);
    }
    pen(box(h.x - 12, h.y - 21.5, wide, 8, 4), c.pad);
    pen(box(h.x - 12, h.y - 21.5, wide, 3.2, 1.6), c.pad2);
  },
  held: (q) => [
    q.hip + Pt(wide - 12, -22),
    if (high > 0) _onTorso(q, high, -21),
  ],
);

/// A pad the chest lies on.
_SideKit _rest({double from = 8, double to = 52, bool leg = true}) => _Kit(
  back: (g, q) {
    if (!leg) return;
    final at = _onTorso(q, (from + to) / 2, 20);
    g.pen(bar(at, Pt(at.x + 6, 3), 5), g.colors.frame);
    g.pen(box(at.x - 26, 1, 58, 4.4, 2.2), g.colors.frame);
  },
  mid: (g, q) {
    g.pen(bar(_onTorso(q, from, 17.6), _onTorso(q, to, 17.6), 8), g.colors.pad);
    g.pen(
      bar(_onTorso(q, from, 20.2), _onTorso(q, to, 20.2), 3),
      g.colors.pad2,
    );
  },
  held: (q) => [_onTorso(q, from, 22), _onTorso(q, to, 22)],
);

/// A step or a box to jump on.
_SideKit _block(double x, double wide, double high) => _Kit(
  back: (g, _) {
    g.pen(box(x + 5, 0, wide, high + 0.8), g.colors.gear2);
    g.pen(box(x, 0, wide, high), g.colors.gear);
  },
  stands: [Pt(x, 0), Pt(x + wide + 5, high)],
);

_SideKit _wall(double x) => _Kit(
  back: (g, _) => g.pen(box(x, 0, 7, 196, 1), g.colors.frame),
  stands: [Pt(x, 0), Pt(x + 7, 196)],
);

/// A bar overhead, or a low one to hang under.
_SideKit _rig(Pt at) => _Kit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(box(at.x - 2.4, 0, 4.8, at.y), c.frame);
    pen(box(at.x - 20, 0, 40, 4), c.frame);
    pen(bar(deep(at, -34), deep(at, 10), 3.2), c.metal);
  },
  grip: (g, _) => g.pen(bar(deep(at, 0), deep(at, 30), 3.2), g.colors.metal),
  stands: [Pt(at.x - 20, 0), at + const Pt(20, 4)],
);

/// Two bars to dip between.
_SideKit _rails(Pt at, [double half = 34]) {
  void one(Gear g, double z, Color color) {
    final a = deep(Pt(at.x - half, at.y - 2), z);
    final b = deep(Pt(at.x + half, at.y - 2), z);
    for (final p in [a, b]) {
      g.pen(bar(p, Pt(p.x, 2), 4), g.colors.frame);
      g.pen(box(p.x - 9, 0, 18, 3.6), g.colors.frame);
    }
    g.pen(bar(a, b, 3.6), color);
  }

  return _Kit(
    back: (g, _) => one(g, -19, g.colors.metal2),
    grip: (g, _) => one(g, 19, g.colors.metal),
    stands: [Pt(at.x - half - 14, 0), Pt(at.x + half + 10, at.y)],
  );
}

/// The arm of a machine, from where it turns to the hands.
_SideKit _lever(Pt pivot, {double? stack, double side = -1}) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    if (stack != null) _tower(g, stack, side, q.angle * 26, 150);
    pen(bar(Pt(pivot.x, 2), pivot, 5), c.frame);
    pen(bar(deep(pivot, -17), q.hand(true), 4), c.frame);
    pen(bar(deep(pivot, 6), q.hand(false), 4.4), c.metal2);
    pen(disc(pivot, 5), c.gear2);
    pen(disc(pivot, 1.8), c.metal);
  },
  grip: (g, q) {
    final d = (q.hand(false) - q.elbow(false)).unit.front;
    final h = q.hand(false);
    g.pen(bar(h - d * 7, h + d * 7, 3.4), g.colors.gear);
  },
  stands: [
    Pt(pivot.x - 4, 0),
    pivot + const Pt(5, 5),
    if (stack != null) ...[Pt(stack + side * 27, 0), Pt(stack, 154)],
  ],
);

/// A round pad that follows a shin or a knee, on an arm from [hinge].
_SideKit _roller(
  Pt Function(SidePose q) at, {
  Pt Function(SidePose q)? hinge,
  double r = 5,
}) => _Kit(
  back: (g, q) {
    final c = g.colors, p = at(q);
    if (hinge?.call(q) case final h?) {
      g.pen(disc(deep(h, -14), 5), c.frame);
      g.pen(bar(deep(h, -14), deep(p, -14), 4), c.frame);
    }
    g.cylinder(deep(p, -2), -14, 0.97, r, 4, c.pad, c.pad2);
  },
  front: (g, q) => g.cylinder(
    deep(at(q), 20),
    -14,
    0.97,
    r,
    5.6,
    g.colors.pad,
    g.colors.pad2,
    1.8,
  ),
  held: (q) => _round(at(q), r),
);

/// A bar with one end on the floor at [pivot], and its plates close to the
/// hands.
_SideKit _landmine(Pt pivot, {double plate = 16, double past = 8}) => _Kit(
  midFar: (g, q) {
    final way = (q.load - pivot).unit, end = q.load + way * past;
    g.pen(bar(pivot, end, 3), g.colors.metal);
    g.pen(box(pivot.x - 8, 0, 16, 6), g.colors.gear2);
    final at = q.load - way * plate;
    final n = way.front;
    for (final (off, r, color) in [
      (0.0, 17.0, g.colors.gear2),
      (4.0, 17.0, g.colors.gear),
    ]) {
      final m = at - way * off;
      g.pen(bar(m + n * r, m - n * r, 4), color);
    }
  },
  stands: [pivot + const Pt(8, 0), pivot - const Pt(8, 0)],
);

// ── From the front ──

_FaceKit _wide({double half = 78, double? y}) => _Kit(
  front: (g, q) => g.barbellWide(y ?? q.grip.y, half),
  held: (q) => [
    Pt(half, (y ?? q.grip.y) + 22),
    Pt(-half, (y ?? q.grip.y) - 22),
  ],
);

_FaceKit _smithWide() => _Kit(
  back: (g, q) {
    for (final x in const [-50.0, 46.0]) {
      g.pen(box(x, 0, 4, 214), g.colors.frame);
      g.pen(box(x - 8, 0, 20, 4), g.colors.frame);
    }
    g.pen(box(-50, 210, 100, 4), g.colors.frame);
  },
  front: (g, q) => g.barbellWide(q.grip.y, 78),
  held: (q) => [Pt(78, q.grip.y + 22), Pt(-78, q.grip.y - 22)],
  stands: const [Pt(-60, 0), Pt(60, 214)],
);

/// Dumbbells from the front: [angle] on the picture, and [k] is 1 when they
/// point at you.
_FaceKit _pair({
  double angle = -14,
  double k = 0.93,
  bool one = false,
  bool turn = false,
}) {
  void draw(Gear g, FrontPose q, {required bool near}) {
    for (final s in [1.0, if (!one) -1.0]) {
      final h = q.hand(s);
      var a = angle * (turn ? s : 1);
      if (turn) {
        final f = (h - q.world(q.half(s).elbow.flip(s), top: true)).unit.front;
        a = atan2(f.y, f.x) / rad + angle;
      }
      g.dumbbell(h, a, k: k, r: 6.6, near: near, far: !near);
    }
  }

  return _Kit(
    front: (g, q) => draw(g, q, near: false),
    over: (g, q) => draw(g, q, near: true),
    held: (q) => [
      ..._round(q.hand(1), 11),
      if (!one) ..._round(q.hand(-1), 11),
    ],
  );
}

_FaceKit _bell({double way = 180, bool both = false, bool one = false}) => _Kit(
  front: (g, q) {
    if (both) {
      g.kettlebell((q.hand(1) + q.hand(-1)) * 0.5, way);
    } else {
      for (final s in [1.0, if (!one) -1.0]) {
        g.kettlebell(q.hand(s), way);
      }
    }
  },
  held: (q) => [..._round(q.hand(1) + dir(way) * 12, 11)],
);

/// Two towers with their cables at the height [y], a hand to each.
_FaceKit _towers(
  double y, {
  double x = 92,
  bool one = false,
  bool cross = false,
}) => _Kit(
  back: (g, q) {
    for (final s in [1.0, if (!one) -1.0]) {
      final h = q.hand(s);
      final at = Pt(x * (cross ? -s : s), y);
      _tower(
        g,
        at.x + 4 * (cross ? -s : s),
        cross ? -s : s,
        ((at - h).length * 0.5 - 14).clamp(0, 70).toDouble(),
      );
      g.pen(disc(at, 5), g.colors.gear2);
      g.pen(disc(at, 1.8), g.colors.metal);
    }
  },
  front: (g, q) {
    for (final s in [1.0, if (!one) -1.0]) {
      final at = Pt(x * (cross ? -s : s), y);
      g.pen(bar(at, q.hand(s), 1.4), g.colors.metal);
    }
  },
  held: (q) => const [],
  stands: [
    if (!one || !cross) Pt(x + 32, 206),
    if (!one || cross) Pt(-x - 32, 206),
  ],
);

/// A band between the hands, or from under the feet.
_FaceKit _bandWide({bool feet = false}) => _Kit(
  front: (g, q) {
    final a = q.hand(1), b = q.hand(-1);
    if (feet) {
      g.pen(bar(const Pt(10, 2), a, 2.6), g.colors.gear);
      g.pen(bar(const Pt(-10, 2), b, 2.6), g.colors.gear);
    } else {
      g.pen(bar(a, b, 2.8), g.colors.gear);
    }
  },
);

/// What is sat on, seen from the front or behind, with a rest for the back.
_FaceKit _stool({double high = 0}) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors, y = q.hipY;
    pen(box(-4, 2, 8, y - 16), c.frame);
    pen(box(-26, 0, 52, 4.4, 2.2), c.frame);
    if (high > 0) {
      pen(box(-15, y - 8, 30, high, 8), c.pad2);
      pen(box(-13, y - 8, 26, high - 2, 7), c.pad);
    }
    pen(box(-22, y - 19, 44, 9, 4.4), c.pad);
    pen(box(-22, y - 19, 44, 3.4, 1.7), c.pad2);
  },
  stands: const [Pt(-26, 0), Pt(26, 0)],
);

/// The bar above, from the front.
_FaceKit _crossbar([double half = 58]) => _Kit(
  back: (g, _) {
    for (final x in [-half, half - 4]) {
      g.pen(box(x, 0, 4.6, 228), g.colors.frame);
      g.pen(box(x - 6, 0, 16.6, 4), g.colors.frame);
    }
    g.pen(box(-half - 2, 224.4, half * 2 + 4, 3.4, 1.7), g.colors.metal);
  },
  stands: [Pt(-half - 8, 0), Pt(half + 8, 230)],
);
