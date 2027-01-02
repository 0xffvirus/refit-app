part of 'lifts.dart';

const _chestHit = {_chest: 1.0, _front: 0.5, _triceps: 0.5};
const _inclineHit = {_chest: 1.0, _front: 0.8, _triceps: 0.5};
const _closeHit = {_triceps: 1.0, _chest: 0.6, _front: 0.4};
const _flyHit = {_chest: 1.0, _front: 0.4};
const _overHit = {_front: 1.0, _sides: 0.8, _triceps: 0.5, _traps: 0.3};
const _sideHit = {_sides: 1.0, _front: 0.3, _traps: 0.4};
const _frontHit = {_front: 1.0, _sides: 0.4, _chest: 0.3};
const _tricepsHit = {_triceps: 1.0};
const _dipHit = {_chest: 1.0, _triceps: 1.0, _front: 0.5};
const _dipUpHit = {_triceps: 1.0, _chest: 0.5, _front: 0.5};
const _pushUpHit = {_chest: 1.0, _triceps: 0.5, _front: 0.5, _abs: 0.4};

/// Lying or leaning on a bench and pushing straight up. [lean] is -90 flat.
SidePose Function(double) _press({
  double lean = -90,
  Pt hip = const Pt(0, 57),
  Leg leg = const Leg(Pt(36, _ankle), z: 14),
  double low = 16,
  double near = 21,
  double down = 15,
  double z = 24,
  double wide = 24,
  double head = 4,
}) => (p) {
  final s = _shoulder(hip, lean), u = dir(lean), f = Pt(u.y, -u.x);
  final top = s + const Pt(1, 62.4);
  final bottom = s - u * down + Pt(0, low) + Pt(f.x * 6, 0);
  return _pose(
    p,
    hip,
    lean,
    head: head,
    leg: leg,
    arm: Arm(
      Pt(
        lerp(top.x, bottom.x, ease(p) * 0.6 + p * 0.4),
        lerp(top.y, bottom.y, p),
      ),
      z: lerp(z, wide, p),
      upper: lerp(30, near, sqrt(p)),
    ),
  );
};

const _down15 = Leg(Pt(46, 30), heel: -30, z: 12);
const _declineHip = Pt(0, 66), _declineLean = -106.0;
SidePose Function(double) _decline({double z = 24, double wide = 24}) => _press(
  lean: _declineLean,
  hip: _declineHip,
  leg: _down15,
  down: 20,
  z: z,
  wide: wide,
);
SidePose Function(double) _incline({double z = 24, double wide = 24}) => _press(
  lean: -55,
  leg: const Leg(Pt(40, _ankle), z: 15),
  low: 7,
  down: 10,
  z: z,
  wide: wide,
  head: 6,
);
SidePose Function(double) _onFloor({double z = 24, double wide = 26}) => _press(
  hip: const Pt(0, 12.5),
  leg: const Leg(Pt(40, _ankle), z: 13),
  low: 27,
  near: 23,
  down: 10,
  z: z,
  wide: wide,
);

final _pressRack = _SideKit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(
      bar(deep(const Pt(-64, 1), -22), deep(const Pt(-64, 104), -22), 5),
      c.frame,
    );
    pen(
      bar(deep(const Pt(-64, 92), -22), deep(const Pt(-57, 96), -22), 3.4),
      c.frame,
    );
  },
  stands: const [Pt(-66, 104)],
);
final _inclinePad = _SideKit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(bar(const Pt(-6, 30), const Pt(-6, 3), 5), c.frame);
    pen(bar(const Pt(-40, 62), const Pt(-26, 3), 5), c.frame);
    pen(box(-40, 1, 58, 4.4, 2.2), c.frame);
  },
  mid: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(bar(_onTorso(q, -2, -17.5), _onTorso(q, 74, -17.5), 8), c.pad);
    pen(bar(_onTorso(q, -2, -20), _onTorso(q, 74, -20), 3), c.pad2);
    pen(box(-10, 35.5, 34, 8, 4), c.pad);
    pen(box(-10, 35.5, 34, 3.2, 1.6), c.pad2);
  },
  held: (q) => [_onTorso(q, 76, -21)],
);
final _declinePad = _SideKit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(bar(const Pt(-52, 30), const Pt(-52, 3), 5), c.frame);
    pen(bar(const Pt(8, 48), const Pt(30, 3), 5), c.frame);
    pen(box(-64, 1, 110, 4.4, 2.2), c.frame);
    pen(bar(const Pt(20, 24), const Pt(38, 34), 4), c.frame);
  },
  mid: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(bar(_onTorso(q, -12, -16.5), _onTorso(q, 72, -16.5), 8), c.pad);
    pen(bar(_onTorso(q, -12, -19), _onTorso(q, 72, -19), 3), c.pad2);
  },
  front: (g, _) => g.cylinder(
    const Pt(38, 40),
    -14,
    0.97,
    5,
    5.6,
    g.colors.pad,
    g.colors.pad2,
    1.8,
  ),
  held: (q) => [_onTorso(q, 74, -20)],
);

/// Arms that open from above the chest to both sides.
SidePose Function(double) _fly({
  double lean = -90,
  Pt hip = const Pt(0, 57),
  Leg leg = const Leg(Pt(36, _ankle), z: 14),
}) => (p) {
  final s = _shoulder(hip, lean), u = dir(lean);
  final a = lerp(4, 80, p) * rad;
  final reach = 58 * cos(a) + 3;
  return _pose(
    p,
    hip,
    lean,
    head: 4,
    leg: leg,
    arm: Arm(
      s + Pt(1, reach) - u * (5 * p),
      z: 17 + 50 * sin(a),
      upper: lerp(30, 15, p),
      fore: lerp(32, 13, p),
      side: -1,
    ),
  );
};

/// Sitting or standing and pushing to the front.
SidePose Function(double) _forward({
  bool sit = true,
  double rise = 0,
  double low = -12,
  double lean = -6,
}) => (p) {
  final hip = sit ? const Pt(0, 57) : _stand(6, 10);
  final s = _shoulder(hip, lean);
  return _pose(
    p,
    hip,
    lean,
    leg: sit ? const Leg(Pt(42, _ankle), z: 13) : const Leg(Pt(14, 8)),
    leg2: sit ? null : const Leg(Pt(-26, 12), heel: 26, toe: 26),
    arm: Arm(
      Pt.mix(s + Pt(17, low), s + Pt(58, low + 4 + rise), p),
      z: lerp(24, 20, p),
      upper: lerp(23, 29, p),
      fore: lerp(27, 32, p),
    ),
  );
};

/// A push-up with the hands and the feet as high as they are put.
SidePose Function(double) _pushUp({
  double hands = 0,
  double feet = 0,
  double top = 56.6,
  double low = 20,
  double z = 22,
  double near = 21.5,
  bool kneel = false,
  _Arm? far,
}) => (p) {
  final y = hands + lerp(top, low, p);
  final Pt hip;
  final double b;
  final Leg leg;
  if (kneel) {
    const knee = Pt(-90, 7);
    b = asin(((y - knee.y) / 94).clamp(-1, 1)) / rad;
    hip = knee + Pt(cos(b * rad), sin(b * rad)) * 44;
    leg = Leg(knee + dir(-58) * 43, heel: 118, knee: knee);
  } else {
    var tilt = 15.0;
    var a = _onToes(-139, 90 - tilt) + Pt(0, feet);
    for (var i = 0; i < 4; i++) {
      tilt = asin(((y - a.y) / 137).clamp(-1, 1)) / rad;
      a = _onToes(-139, 90 - tilt) + Pt(0, feet);
    }
    b = tilt;
    hip = a + Pt(cos(b * rad), sin(b * rad)) * 87;
    leg = Leg(a, heel: 90 - b, toe: 90 - b, z: 8);
  }
  final s = _shoulder(hip, 90 - b);
  return _pose(
    p,
    hip,
    90 - b,
    head: -8,
    leg: leg,
    arm: Arm(
      Pt(-4.5, hands + 3),
      flat: true,
      fore: 26 + (top - 56.6).clamp(0, 6),
      upper: lerp(30, near, sqrt(p)),
      z: z,
    ),
    arm2: far?.from(s),
  );
};

/// Between two bars, leaning forward or upright.
SidePose Function(double) _dip({
  double lean = 24,
  double feet = 236,
  double hand = 104,
}) => (p) {
  const x = 0.0;
  final a = lerp(lean * 0.3, lean, p);
  final s = Pt(x + lerp(2, lean > 12 ? 14 : 8, p), hand + lerp(60, 30, p));
  final hip = s - dir(a) * 50;
  return _pose(
    p,
    hip,
    a,
    head: -a * 0.5,
    leg: Leg(hip + dir(184) * 44 + dir(feet) * 43, heel: feet - 180 + 24),
    arm: Arm(Pt(x, hand), z: 21, fore: 31),
  );
};
final _dipRails = _rails(const Pt(0, 104));

// ── Over the head ──

const _racked = Pt(20, 50), _raised = Pt(17.5, 55);

/// Hands from beside the shoulders to over the head, from the front.
FrontPose Function(double) _overhead({
  double wide = 27,
  double narrow = 22,
  bool sit = false,
  double dip = 0,
  double upperLow = 24,
}) => (p) {
  final base = sit ? 57.0 : 95 - dip * sin(pi * clamp01(p * 3));
  final s = Pt(lerp(20, 17.5, p), lerp(50, 55, p));
  final way = lerp(160, 12, p);
  final elbow =
      s + Pt(0, base) + dir(way) * (lerp(upperLow, 30, p) - 4 * sin(pi * p));
  final x = lerp(wide, narrow, p), reach = elbow.x - x;
  final grip = Pt(x, elbow.y + sqrt(max(0, 33 * 33 - reach * reach)));
  final down = 95 - base;
  final half = _Half(
    _Arm(grip),
    sit ? _kneeSat : Pt(11 + down * 0.35, 51.5),
    sit ? _ankleSat : _ankleFront,
  );
  return FrontPose(
    hipY: base,
    shoulder: s + Pt(0, base),
    elbow: elbow,
    grip: grip,
    knee: half.knee,
    ankle: half.ankle,
    angle: p,
  );
};
final _chair = _stool(high: 74);

/// Arms up at the sides, as far as [to] degrees from hanging.
FrontPose Function(double) _wings({
  double from = 12,
  double to = 86,
  bool sit = false,
  bool one = false,
  double bent = 10,
}) {
  _Face at(double t, double a) {
    final arm = _Arm.turned(180 - a, 180 - a + bent);
    final s = Pt(20, 50 + 1.5 * t);
    return sit
        ? _Face.sit(t, arm, shoulder: s)
        : _Face.stand(
            t,
            arm,
            shoulder: one ? const Pt(20, 50) : s,
            arm2: one ? _akimbo : null,
          );
  }

  return _faces([at(0, from), at(1, to)]);
}

/// Straight arms to the front, from the side.
SidePose Function(double) _ahead({
  double to = 92,
  double from = 174,
  double z = 17,
  double lean = -1,
}) => _film([
  _Still(0, _stand(2, 3), lean, arm: _Arm.turned(from, from - 6, z: z)),
  _Still(1, _stand(2, 3), lean, arm: _Arm.turned(to, to - 6, z: z)),
]);

/// Elbows lead a bar up along the body.
final _upright = _faces([
  _Face.stand(0, const _Arm(Pt(15, 84), side: 1, upper: 30, fore: 32)),
  _Face.stand(
    1,
    const _Arm(Pt(13, 139), side: 1, upper: 27, fore: 27),
    shoulder: const Pt(20, 52.5),
  ),
]);

// ── Triceps ──

/// A still upper arm and a lower arm that straightens.
SidePose Function(double) _extend({
  required Pt hip,
  required double lean,
  required double upper,
  required double bent,
  double straight = 0,
  _Leg leg = const _Leg(_foot),
  _Leg? leg2,
  double z = 12,
  double head = 0,
  _Arm? far,
  double short = 30,
}) => _film([
  _Still(
    0,
    hip,
    lean,
    head: head,
    leg: leg,
    leg2: leg2,
    arm: _Arm.turned(upper, bent, z: z, upper: short),
    arm2: far,
  ),
  _Still(
    1,
    hip,
    lean,
    head: head,
    leg: leg,
    leg2: leg2,
    arm: _Arm.turned(upper + straight * 0.1, straight, z: z, upper: short),
    arm2: far,
  ),
]);

/// Pushing down in front of a tower, as in the triceps pushdown.
SidePose _pushed(double p) => _legacyPushdown(p);
final SidePose Function(double) _legacyPushdown = _extend(
  hip: _stand(6, 8),
  lean: 12,
  upper: 185,
  bent: 68,
  straight: 171,
  head: -6,
);

const _seatLeg = _Leg(Pt(42, 8));

/// The top of a push-up or a plank on the hands.
const _high0 = 56.6;

final _pushLifts = <String, Lift>{
  // ── Chest ──
  'incline_bench': _lift(
    _inclineHit,
    _incline(),
    effort: Effort.back,
    kit: [_inclinePad, _bar()],
  ),
  'dumbbell_bench': _lift(
    _chestHit,
    _press(z: 18, wide: 27),
    effort: Effort.back,
    tell: 0.55,
    kit: [_bench(), _bells(across: true)],
  ),
  'smith_bench': _lift(
    _chestHit,
    _press(),
    effort: Effort.back,
    kit: [_smith(-42), _bench()],
  ),
  'cable_bench': _lift(
    _chestHit,
    _press(z: 18, wide: 27),
    effort: Effort.back,
    tell: 0.4,
    kit: [
      _bench(),
      _Kit<SidePose>(
        back: (g, q) {
          _tower(g, -108, -1, q.angle * 20);
          g.pen(bar(const Pt(-106, 20), q.hand(true), 1.4), g.colors.metal2);
        },
        grip: (g, q) =>
            g.pen(bar(const Pt(-106, 20), q.hand(false), 1.4), g.colors.metal),
        stands: const [Pt(-134, 0), Pt(-108, 208)],
      ),
    ],
  ),
  'close_grip_bench': _lift(
    _closeHit,
    _press(z: 10, wide: 12, near: 27, down: 24, low: 15),
    effort: Effort.back,
    kit: [_pressRack, _bench(), _bar()],
  ),
  'wide_grip_bench': _lift(
    _chestHit,
    _press(z: 36, wide: 38, near: 19, down: 10),
    effort: Effort.back,
    kit: [_pressRack, _bench(), _bar()],
  ),
  'feet_up_bench': _lift(
    {..._chestHit, _abs: 0.4},
    _press(
      leg: Leg(
        const Pt(0, 57) + dir(18) * 44 + dir(100) * 43,
        heel: -80,
        knee: const Pt(0, 57) + dir(18) * 44,
        z: 9,
      ),
    ),
    effort: Effort.back,
    kit: [_pressRack, _bench(), _bar()],
  ),
  'decline_bench': _lift(
    _chestHit,
    _decline(),
    effort: Effort.back,
    kit: [_declinePad, _bar()],
  ),
  'decline_dumbbell': _lift(
    _chestHit,
    _decline(z: 18, wide: 27),
    effort: Effort.back,
    tell: 0.5,
    kit: [_declinePad, _bells(across: true)],
  ),
  'smith_decline': _lift(
    _chestHit,
    _decline(),
    effort: Effort.back,
    kit: [_smith(-40), _declinePad],
  ),
  'smith_incline': _lift(
    _inclineHit,
    _incline(),
    effort: Effort.back,
    kit: [_smith(-30), _inclinePad],
  ),
  'floor_press': _lift(
    _closeHit,
    _onFloor(),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'dumbbell_floor_press': _lift(
    _closeHit,
    _onFloor(z: 18, wide: 27),
    effort: Effort.back,
    tell: 0.3,
    kit: [_bells(across: true)],
  ),
  'hex_press': _lift(
    {..._chestHit, _triceps: 0.6},
    _press(z: 7, wide: 8, near: 25, down: 12),
    effort: Effort.back,
    tell: 0.4,
    kit: [_bench(), _bells()],
  ),
  'chest_press': _lift(
    _chestHit,
    _forward(),
    kit: [_seat(), _lever(const Pt(34, 190), stack: -66)],
  ),
  'incline_chest_press': _lift(
    _inclineHit,
    _forward(rise: 26, low: -8, lean: -22),
    kit: [_seat(), _lever(const Pt(-30, 176), stack: -66)],
  ),
  'decline_chest_press': _lift(
    _chestHit,
    _forward(rise: -26, low: -14),
    kit: [_seat(), _lever(const Pt(34, 190), stack: -66)],
  ),
  'plate_chest_press': _lift(
    _chestHit,
    _forward(),
    kit: [
      _seat(),
      _lever(const Pt(30, 184)),
      _Kit<SidePose>(
        back: (g, q) => g.plate(
          Pt.mix(const Pt(30, 184), q.load, 0.55) + const Pt(6, 2),
          17,
        ),
      ),
    ],
  ),
  'cable_chest_press': _lift(
    _chestHit,
    _forward(sit: false, lean: 8),
    kit: [_cable(const Pt(-56, 138), side: -1, end: _End.handle)],
  ),
  'band_chest_press': _lift(
    _chestHit,
    _forward(sit: false, lean: 8),
    kit: [_post(-70), _band(const Pt(-70, 136))],
  ),
  'chest_fly': _lift(
    _flyHit,
    _fly(),
    effort: Effort.back,
    tell: 0.5,
    kit: [_bench(), _bells(across: false)],
  ),
  'incline_chest_fly': _lift(
    {_chest: 1.0, _front: 0.6},
    _fly(lean: -55, leg: const Leg(Pt(40, _ankle), z: 15)),
    effort: Effort.back,
    tell: 0.5,
    kit: [_inclinePad, _bells()],
  ),
  'decline_chest_fly': _lift(
    _flyHit,
    _fly(lean: _declineLean, hip: _declineHip, leg: _down15),
    effort: Effort.back,
    tell: 0.5,
    kit: [_declinePad, _bells()],
  ),
  'pec_deck': _lift(
    _flyHit,
    _faces([
      _Face.sit(0, const _Arm.turned(96, 60, upper: 29, fore: 30)),
      _Face.sit(1, const _Arm(Pt(7, 106), side: 1, upper: 17, fore: 24)),
    ]),
    tell: 0.3,
    kit: [_chair, _padArms],
  ),
  'chest_fly_machine': _lift(
    _flyHit,
    _faces([
      _Face.sit(0, const _Arm.turned(94, 84)),
      _Face.sit(1, const _Arm(Pt(6, 100), side: 1, upper: 20, fore: 26)),
    ]),
    tell: 0.3,
    kit: [_chair, _padArms],
  ),
  'seated_cable_fly': _lift(
    _flyHit,
    _faces([
      _Face.sit(0, const _Arm.turned(94, 84)),
      _Face.sit(1, const _Arm(Pt(6, 98), side: 1, upper: 20, fore: 26)),
    ]),
    tell: 0.3,
    kit: [_chair, _towers(100)],
  ),
  'cable_crossover': _lift(
    _flyHit,
    _faces([
      _Face.stand(0, const _Arm.turned(72, 60)),
      _Face.stand(1, const _Arm(Pt(6, 98), side: 1, upper: 27, fore: 30)),
    ]),
    tell: 0.6,
    kit: [_towers(190)],
  ),
  'low_cable_crossover': _lift(
    _inclineHit,
    _faces([
      _Face.stand(0, const _Arm.turned(146, 140)),
      _Face.stand(1, const _Arm(Pt(7, 148), side: 1, upper: 22, fore: 30)),
    ]),
    tell: 0.6,
    kit: [_towers(16)],
  ),
  'single_arm_crossover': _lift(
    _flyHit,
    _faces([
      _Face.stand(0, const _Arm.turned(76, 64), arm2: _akimbo),
      _Face.stand(
        1,
        const _Arm(Pt(0, 100), side: 1, upper: 27, fore: 30),
        arm2: _akimbo,
      ),
    ]),
    tell: 0.5,
    kit: [_towers(180, one: true)],
  ),
  'band_fly': _lift(
    _flyHit,
    _faces([
      _Face.stand(0, const _Arm.turned(92, 84)),
      _Face.stand(1, const _Arm(Pt(6, 138), side: 1, upper: 20, fore: 26)),
    ]),
    tell: 0.4,
    kit: [
      _Kit<FrontPose>(
        back: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.pen(box(s * 84 - 2.5, 0, 5, 190), g.colors.frame);
            g.pen(bar(Pt(s * 84, 142), q.hand(s), 2.8), g.colors.gear);
          }
        },
        stands: const [Pt(88, 190), Pt(-88, 0)],
      ),
    ],
  ),
  'suspension_fly': _lift(
    {..._flyHit, _abs: 0.4},
    _hungFly,
    effort: Effort.back,
    tell: 0.4,
    kit: [_straps(const Pt(-14, 214))],
  ),
  'dumbbell_pullover': _lift(
    const {_chest: 1, _lats: 0.8, _triceps: 0.3},
    _film([
      const _Still(
        0,
        Pt(0, 57),
        -90,
        head: 4,
        leg: _Leg(Pt(36, 8), z: 14),
        arm: _Arm.turned(8, -4, z: 6),
      ),
      const _Still(
        1,
        Pt(0, 57),
        -90,
        head: 4,
        leg: _Leg(Pt(36, 8), z: 14),
        arm: _Arm.turned(-62, -84, z: 6),
      ),
    ]),
    effort: Effort.back,
    tell: 0.6,
    kit: [
      _bench(),
      _Kit<SidePose>(
        grip: (g, q) => g.dumbbell(
          q.load + (q.hand(false) - q.elbow(false)).unit * 9,
          90 - _wayOf(q),
        ),
        held: (q) => _round(q.load, 18),
      ),
    ],
  ),
  'plate_press': _lift(
    const {_chest: 1, _front: 0.6, _triceps: 0.4},
    _film([
      _Still(
        0,
        _stand(2, 3),
        0,
        arm: const _Arm(Pt(22, 131), z: 8, upper: 26, fore: 28),
      ),
      _Still(1, _stand(2, 3), 0, arm: const _Arm(Pt(58, 136), z: 8)),
    ]),
    kit: [_disc()],
  ),

  // ── Push-ups ──
  'incline_push_up': _lift(
    _pushUpHit,
    _pushUp(hands: 42),
    effort: Effort.back,
    tell: 0.1,
    kit: [_block(-28, 52, 42)],
  ),
  'decline_push_up': _lift(
    {..._pushUpHit, _front: 0.8},
    _pushUp(feet: 44),
    effort: Effort.back,
    tell: 0.1,
    kit: [_bench(from: -160, to: -104, top: 44)],
  ),
  'kneeling_push_up': _lift(
    _pushUpHit,
    _pushUp(kneel: true),
    effort: Effort.back,
    tell: 0.1,
  ),
  'diamond_push_up': _lift(
    {..._closeHit, _abs: 0.4},
    _pushUp(z: 5, near: 27),
    effort: Effort.back,
    tell: 0.3,
  ),
  'close_grip_push_up': _lift(
    {..._closeHit, _abs: 0.4},
    _pushUp(z: 13, near: 26),
    effort: Effort.back,
    tell: 0.3,
  ),
  'weighted_push_up': _lift(
    _pushUpHit,
    _pushUp(),
    effort: Effort.back,
    tell: 0.1,
    kit: [
      _Kit<SidePose>(
        mid: (g, q) {
          for (final (off, color) in [
            (-16.0, g.colors.gear2),
            (-20.0, g.colors.gear),
          ]) {
            g.pen(bar(_onTorso(q, 20, off), _onTorso(q, 50, off), 4), color);
          }
        },
      ),
    ],
  ),
  'ring_push_up': _lift(
    _pushUpHit,
    _pushUp(hands: 14),
    effort: Effort.back,
    tell: 0.1,
    kit: [_straps(const Pt(-4, 190), rings: true)],
  ),
  'clap_push_up': _lift(
    _pushUpHit,
    _film([
      _still(0, _pushUp()(0)),
      _still(0.45, _pushUp()(1)),
      _still(0.7, _pushUp()(0)),
      _still(
        1,
        _pushUp(top: 72)(0),
        arm: const _Arm(Pt(6, 30), z: 3, upper: 26, fore: 28),
      ),
    ]),
    tempo: (1.2, 0.05, 1.1, 0.3),
    tell: 1,
  ),
  'one_arm_push_up': _lift(
    {..._pushUpHit, _triceps: 0.8, _obliques: 0.5},
    _pushUp(far: const _Arm.turned(262, 200, upper: 26, fore: 22)),
    effort: Effort.back,
    tell: 0.4,
  ),
  'pike_push_up': _lift(
    const {_front: 1, _triceps: 0.8, _sides: 0.5},
    _film([
      _Still(
        0,
        const Pt(-36, 90),
        146,
        head: -10,
        leg: _Leg(_onToes(-84, 34), heel: 34, toe: 34),
        arm: const _Arm(Pt(10, 3), flat: true, side: -1, z: 20, fore: 28),
      ),
      _Still(
        1,
        const Pt(-30, 82),
        158,
        head: -6,
        leg: _Leg(_onToes(-84, 40), heel: 40, toe: 40),
        arm: const _Arm(
          Pt(10, 3),
          flat: true,
          side: -1,
          z: 24,
          upper: 24,
          fore: 26,
        ),
      ),
    ]),
    effort: Effort.back,
    tell: 0.3,
  ),
  'handstand_push_up': _lift(
    const {_front: 1, _triceps: 0.8, _sides: 0.6, _traps: 0.5},
    _film([
      const _Still(
        0,
        Pt(0, 113),
        180,
        leg: _Leg.turned(1, 1, point: 20),
        arm: _Arm(Pt(-3, 3), flat: true, z: 22),
      ),
      const _Still(
        1,
        Pt(2, 85),
        178,
        leg: _Leg.turned(2, 2, point: 20),
        arm: _Arm(Pt(-8, 3), flat: true, z: 26, upper: 24, fore: 26, side: -1),
      ),
    ]),
    effort: Effort.back,
    tell: 0.2,
    kit: [_wall(19)],
  ),
  'handstand_hold': _lift(
    const {_front: 1, _triceps: 0.5, _sides: 0.6, _abs: 0.5, _traps: 0.5},
    _film([
      const _Still(
        0,
        Pt(-2, 112),
        181,
        leg: _Leg.turned(-5, -5, point: 20),
        arm: _Arm(Pt(-3, 3), flat: true, z: 20),
      ),
      const _Still(
        1,
        Pt(0, 113),
        180,
        leg: _Leg.turned(1, 1, point: 30),
        arm: _Arm(Pt(-3, 3), flat: true, z: 20),
      ),
    ]),
    effort: Effort.hold,
  ),
  'burpee': _lift(
    _burpeeHit,
    _burpee(0),
    tempo: (2.1, 0.15, 1.6, 0.3),
    tell: 0.5,
  ),
  'burpee_broad_jump': _lift(
    _burpeeHit,
    _burpee(50),
    tempo: (2.1, 0.15, 1.6, 0.3),
    tell: 1,
  ),
  'burpee_over_bar': _lift(
    _burpeeHit,
    _burpee(64),
    tempo: (2.1, 0.15, 1.6, 0.3),
    tell: 1,
    kit: [
      _Kit<SidePose>(
        back: (g, _) => g.barbellFar(const Pt(52, 22.5)),
        front: (g, _) => g.barbellNear(const Pt(52, 22.5)),
        held: (_) => _round(const Pt(52, 22.5), 23),
      ),
    ],
  ),

  // ── Dips ──
  'dip': _lift(_dipHit, _dip(), effort: Effort.back, kit: [_dipRails]),
  'weighted_dip': _lift(
    _dipHit,
    _dip(),
    effort: Effort.back,
    kit: [_dipRails, _hungPlate],
  ),
  'assisted_dip': _lift(
    _dipHit,
    _dip(feet: 262),
    effort: Effort.back,
    kit: [_dipRails, _liftPad],
  ),
  'triceps_dip': _lift(
    _dipUpHit,
    _dip(lean: 5),
    effort: Effort.back,
    kit: [_dipRails],
  ),
  'weighted_triceps_dip': _lift(
    _dipUpHit,
    _dip(lean: 5),
    effort: Effort.back,
    kit: [_dipRails, _hungPlate],
  ),
  'assisted_triceps_dip': _lift(
    _dipUpHit,
    _dip(lean: 5, feet: 262),
    effort: Effort.back,
    kit: [_dipRails, _liftPad],
  ),
  'ring_dip': _lift(
    _dipHit,
    _dip(lean: 16),
    effort: Effort.back,
    kit: [_straps(const Pt(0, 236), rings: true)],
  ),
  'bench_dip': _lift(
    _dipUpHit,
    _film([
      const _Still(
        0,
        Pt(16, 58),
        -4,
        leg: _Leg(Pt(92, 10), heel: -40),
        arm: _Arm(Pt(-6, 47), z: 20),
      ),
      const _Still(
        1,
        Pt(18, 30),
        0,
        leg: _Leg(Pt(92, 10), heel: -40),
        arm: _Arm(Pt(-6, 47), z: 20),
      ),
    ]),
    effort: Effort.back,
    kit: [_bench(from: -52, to: 2, top: 45)],
  ),
  'floor_dip': _lift(
    _dipUpHit,
    _film([
      const _Still(
        0,
        Pt(2, 30),
        -32,
        leg: _Leg(Pt(54, 8)),
        arm: _Arm(Pt(-34, 4), z: 20, flat: true, fore: 28),
      ),
      const _Still(
        1,
        Pt(2, 18),
        -36,
        leg: _Leg(Pt(54, 8)),
        arm: _Arm(Pt(-34, 4), z: 20, flat: true, fore: 28),
      ),
    ]),
    effort: Effort.back,
  ),
  'machine_dip': _lift(
    _dipUpHit,
    _film([
      const _Still(
        0,
        Pt(0, 57),
        4,
        leg: _seatLeg,
        arm: _Arm(Pt(18, 92), z: 22),
      ),
      const _Still(
        1,
        Pt(0, 57),
        8,
        leg: _seatLeg,
        arm: _Arm(Pt(18, 48), z: 22),
      ),
    ]),
    kit: [_seat(), _lever(const Pt(-36, 84), stack: -66)],
  ),

  // ── Shoulders ──
  'dumbbell_shoulder': _lift(
    _overHit,
    _overhead(sit: true),
    tell: 0.45,
    kit: [_chair, _pair(angle: 0, k: 0.2)],
  ),
  'standing_dumbbell_press': _lift(
    _overHit,
    _overhead(),
    tell: 0.45,
    kit: [_pair(angle: 0, k: 0.2)],
  ),
  'arnold_press': _lift(
    _overHit,
    _faces([
      _Face.sit(0, const _Arm(Pt(10, 116), side: 1, upper: 15, fore: 24)),
      _Face.sit(0.45, const _Arm(Pt(31, 127), side: -1, upper: 24, fore: 33)),
      _Face.sit(1, const _Arm(Pt(21, 168), side: -1), shoulder: _raised),
    ]),
    tell: 0.5,
    kit: [_chair, _pair(angle: 0, k: 0.3)],
  ),
  'seated_overhead_press': _lift(
    _overHit,
    _overhead(sit: true, narrow: 26, wide: 26),
    tell: 0.45,
    kit: [_chair, _wide()],
  ),
  'smith_overhead_press': _lift(
    _overHit,
    _overhead(sit: true, narrow: 26, wide: 26),
    tell: 0.45,
    kit: [_smithWide(), _chair],
  ),
  'machine_shoulder_press': _lift(
    _overHit,
    _overhead(sit: true, wide: 30, narrow: 24),
    tell: 0.45,
    kit: [_chair, _pressArms()],
  ),
  'plate_shoulder_press': _lift(
    _overHit,
    _overhead(sit: true, wide: 30, narrow: 24),
    tell: 0.45,
    kit: [_chair, _pressArms(plates: true)],
  ),
  'push_press': _lift(
    {..._overHit, _quads: 0.5, _glutes: 0.4},
    _overhead(dip: 16, wide: 25.5, narrow: 25.5),
    tempo: (1, 0.45, 1.6, 0.4),
    tell: 0.45,
    kit: [_wide()],
  ),
  'kettlebell_press': _lift(
    _overHit,
    _faces([
      _Face.stand(
        0,
        const _Arm(Pt(16, 138), side: 1, upper: 22, fore: 24),
        arm2: _akimbo,
      ),
      _Face.stand(1, const _Arm(Pt(21, 207), side: 1), arm2: _akimbo),
    ]),
    tell: 0.6,
    kit: [
      _Kit<FrontPose>(
        front: (g, q) => g.kettlebell(q.hand(1), 132),
        held: (q) => _round(q.hand(1) + dir(132) * 12, 11),
      ),
    ],
  ),
  'landmine_press': _lift(
    const {_front: 1, _chest: 0.6, _triceps: 0.5},
    _film([
      _Still(
        0,
        _stand(4, 8),
        8,
        leg: const _Leg(Pt(12, 8)),
        leg2: const _Leg(Pt(-30, 12), heel: 24, toe: 24),
        arm: const _Arm(Pt(22, 142), upper: 26, fore: 28),
        arm2: const _Arm.turned(168, 150),
      ),
      _Still(
        1,
        _stand(8, 6),
        14,
        leg: const _Leg(Pt(12, 8)),
        leg2: const _Leg(Pt(-30, 12), heel: 24, toe: 24),
        arm: const _Arm(Pt(50, 186)),
        arm2: const _Arm.turned(190, 170),
      ),
    ]),
    tell: 0.5,
    kit: [_landmine(const Pt(150, 4))],
  ),
  'cable_lateral_raise': _lift(
    _sideHit,
    _wings(),
    kit: [_towers(16, cross: true)],
  ),
  'single_arm_cable_lateral_raise': _lift(
    _sideHit,
    _wings(one: true),
    kit: [_towers(16, one: true, cross: true)],
  ),
  'band_lateral_raise': _lift(_sideHit, _wings(), kit: [_bandWide(feet: true)]),
  'seated_lateral_raise': _lift(
    _sideHit,
    _wings(sit: true, from: 16),
    kit: [_stool(), _pair()],
  ),
  'machine_lateral_raise': _lift(
    _sideHit,
    _faces([
      _Face.sit(0, const _Arm.turned(166, 120, upper: 29, fore: 18)),
      _Face.sit(
        1,
        const _Arm.turned(94, 90, upper: 29, fore: 20),
        shoulder: const Pt(20, 51.5),
      ),
    ]),
    kit: [
      _chair,
      _Kit<FrontPose>(
        back: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.pen(
              bar(
                Pt(s * 20, 112),
                q.world(q.elbow.flip(s)) + Pt(s * 5, 5),
                4.4,
              ),
              g.colors.frame,
            );
          }
        },
        front: (g, q) {
          for (final s in const [1.0, -1.0]) {
            final a = q.shoulder, e = q.elbow, n = (e - a).unit;
            final out = (n.front.y > 0 ? n.front : -n.front) * 8;
            final m = Pt.mix(a, e, 0.8) + out;
            g.pen(
              bar((m - n * 8).flip(s), (m + n * 9).flip(s), 6),
              g.colors.pad,
            );
          }
        },
      ),
    ],
  ),
  'front_raise': _lift(_frontHit, _ahead(), kit: [_bells(across: true)]),
  'barbell_front_raise': _lift(_frontHit, _ahead(z: 20), kit: [_bar(0.6)]),
  'cable_front_raise': _lift(
    _frontHit,
    _ahead(from: 188, z: 8),
    kit: [_cable(const Pt(-44, 20), side: -1)],
  ),
  'band_front_raise': _lift(_frontHit, _ahead(), kit: [_band(const Pt(8, 2))]),
  'plate_front_raise': _lift(_frontHit, _ahead(z: 8), kit: [_disc()]),
  'overhead_plate_raise': _lift(
    {..._frontHit, _traps: 0.5},
    _ahead(to: 6, z: 8),
    kit: [_disc()],
  ),
  'suspension_front_raise': _lift(
    {..._frontHit, _abs: 0.5},
    _film([
      _Still(
        0,
        const Pt(0, 8) + dir(-24) * 87,
        -24,
        leg: const _Leg(Pt(0, 8), heel: -24),
        arm: const _Arm.turned(72, 72),
      ),
      _Still(
        1,
        const Pt(0, 8) + dir(-6) * 87,
        -6,
        leg: const _Leg(Pt(0, 8), heel: -6),
        arm: const _Arm.turned(20, 20),
      ),
    ]),
    kit: [_straps(const Pt(70, 226))],
  ),
  'around_the_world': _lift(
    const {_front: 1, _sides: 1, _chest: 0.5, _traps: 0.4},
    _wings(from: 10, to: 168, bent: 6),
    tell: 0.55,
    kit: [_pair()],
  ),
  'kettlebell_around_the_world': _lift(
    const {_abs: 0.8, _obliques: 0.8, _front: 0.5, _forearms: 0.5},
    _faces([
      _Face.stand(
        0,
        const _Arm(Pt(38, 92), side: -1),
        arm2: const _Arm.turned(160, 174),
      ),
      _Face.stand(
        0.5,
        const _Arm(Pt(5, 84), side: 1),
        arm2: const _Arm(Pt(5, 84), side: 1),
      ),
      _Face.stand(
        1,
        const _Arm.turned(160, 174),
        arm2: const _Arm(Pt(38, 92), side: -1),
      ),
    ]),
    tell: 0.5,
    kit: [
      _Kit<FrontPose>(
        front: (g, q) =>
            g.kettlebell(q.angle < 0.5 ? q.hand(1) : q.hand(-1), 180),
        held: (q) => _round(q.hand(1) + const Pt(0, -12), 11),
      ),
    ],
  ),
  'barbell_upright_row': _lift(_uprightHit, _upright, kit: [_wide(half: 66)]),
  'dumbbell_upright_row': _lift(
    _uprightHit,
    _upright,
    kit: [_pair(angle: 0, k: 0.3)],
  ),
  'cable_upright_row': _lift(
    _uprightHit,
    _upright,
    kit: [
      _Kit<FrontPose>(
        back: (g, q) {
          _tower(g, -12, 1, q.angle * 40);
        },
        front: (g, q) {
          g.pen(box(-0.8, 8, 1.6, q.grip.y - 8), g.colors.metal);
          g.pen(box(-22, q.grip.y - 1.5, 44, 3, 1.5), g.colors.metal);
          g.pen(disc(const Pt(0, 9), 5), g.colors.gear2);
        },
        stands: const [Pt(20, 206)],
      ),
    ],
  ),

  // ── Triceps ──
  'triceps_rope_pushdown': _lift(
    _tricepsHit,
    _pushed,
    kit: [_cable(const Pt(45, 200), end: _End.rope)],
  ),
  'reverse_grip_pushdown': _lift(
    const {_triceps: 1, _forearms: 0.4},
    _pushed,
    kit: [_cable(const Pt(45, 200))],
  ),
  'single_arm_pushdown': _lift(
    _tricepsHit,
    _extend(
      hip: _stand(6, 8),
      lean: 12,
      upper: 185,
      bent: 68,
      straight: 171,
      head: -6,
      z: 17,
      far: const _Arm.turned(172, 168),
    ),
    kit: [_cable(const Pt(45, 200), end: _End.handle)],
  ),
  'cable_overhead_extension': _lift(
    _tricepsHit,
    _film([
      _Still(
        0,
        _stand(10, 4),
        22,
        leg: const _Leg(Pt(20, 8)),
        leg2: const _Leg(Pt(-30, 14), heel: 30, toe: 30),
        arm: const _Arm.turned(18, -116, z: 8),
      ),
      _Still(
        1,
        _stand(10, 4),
        22,
        leg: const _Leg(Pt(20, 8)),
        leg2: const _Leg(Pt(-30, 14), heel: 30, toe: 30),
        arm: const _Arm.turned(30, 34, z: 8),
      ),
    ]),
    tell: 0.3,
    kit: [_cable(const Pt(-52, 128), side: -1, end: _End.rope)],
  ),
  'dumbbell_overhead_extension': _lift(
    _tricepsHit,
    _extend(
      hip: const Pt(0, 57),
      lean: -2,
      upper: 6,
      bent: -140,
      straight: 2,
      leg: _seatLeg,
      z: 7,
    ),
    tell: 0.3,
    kit: [_seat(high: 50), _tailBell],
  ),
  'barbell_overhead_extension': _lift(
    _tricepsHit,
    _extend(
      hip: _stand(2, 3),
      lean: 0,
      upper: 8,
      bent: -138,
      straight: 2,
      z: 14,
    ),
    tell: 0.3,
    kit: [_bar(0.55)],
  ),
  'single_arm_extension': _lift(
    _tricepsHit,
    _extend(
      hip: const Pt(0, 57),
      lean: -2,
      upper: 4,
      bent: -140,
      straight: 2,
      leg: _seatLeg,
      far: const _Arm(Pt(20, 66), upper: 27, fore: 29),
    ),
    tell: 0.3,
    kit: [_seat(high: 50), _bells(across: true, both: false)],
  ),
  'machine_triceps_extension': _lift(
    _tricepsHit,
    _extend(
      hip: const Pt(0, 57),
      lean: 2,
      upper: 100,
      bent: 12,
      straight: 112,
      leg: _seatLeg,
      z: 15,
    ),
    kit: [
      _seat(),
      _stack(-66),
      _SideKit(
        back: (g, q) {
          final e = q.elbow(false);
          g.pen(bar(const Pt(40, 3), Pt(40, e.y - 12), 5), g.colors.frame);
          g.pen(bar(e, q.hand(false), 4), g.colors.frame);
        },
        mid: (g, q) {
          final e = q.elbow(true);
          g.pen(
            bar(e + const Pt(-16, -6), e + const Pt(10, -10), 8),
            g.colors.pad,
          );
        },
      ),
    ],
  ),
  'band_triceps_extension': _lift(
    _tricepsHit,
    _pushed,
    kit: [_post(54), _band(const Pt(50, 196))],
  ),
  'suspension_triceps_extension': _lift(
    {_triceps: 1.0, _abs: 0.4},
    _film([
      _Still(
        0,
        const Pt(-30, 8) + dir(56) * 87,
        56,
        head: -14,
        leg: const _Leg(Pt(-30, 10), heel: 40, toe: 40),
        arm: const _Arm.turned(48, -70, z: 10),
      ),
      _Still(
        1,
        const Pt(-30, 8) + dir(36) * 87,
        36,
        head: -8,
        leg: const _Leg(Pt(-30, 10), heel: 30, toe: 30),
        arm: const _Arm.turned(92, 96, z: 10),
      ),
    ]),
    tell: 0.3,
    kit: [_straps(const Pt(70, 222))],
  ),
  'skull_crusher': _lift(
    _tricepsHit,
    _crusher,
    effort: Effort.back,
    tell: 0.7,
    kit: [_bench(), _bar(0.55)],
  ),
  'dumbbell_skull_crusher': _lift(
    _tricepsHit,
    _crusher,
    effort: Effort.back,
    tell: 0.7,
    kit: [_bench(), _bells()],
  ),
  'jm_press': _lift(
    const {_triceps: 1, _chest: 0.5, _front: 0.3},
    _film([
      const _Still(
        0,
        Pt(0, 57),
        -90,
        head: 4,
        leg: _Leg(Pt(36, 8), z: 14),
        arm: _Arm.turned(2, 0, z: 15),
      ),
      const _Still(
        1,
        Pt(0, 57),
        -90,
        head: 4,
        leg: _Leg(Pt(36, 8), z: 14),
        arm: _Arm.turned(62, -62, z: 15, upper: 27),
      ),
    ]),
    effort: Effort.back,
    tell: 0.7,
    kit: [_bench(), _bar()],
  ),
  'wide_elbow_press': _lift(
    const {_triceps: 1, _chest: 0.5},
    _press(z: 7, wide: 7, near: 16, down: 8, low: 20),
    effort: Effort.back,
    tell: 0.5,
    kit: [_bench(), _bells(across: true)],
  ),
  'dumbbell_kickback': _lift(
    _tricepsHit,
    _kickArm,
    kit: [_bench(from: 4, to: 92, top: 46), _bells(both: false)],
  ),
  'cable_triceps_kickback': _lift(
    _tricepsHit,
    _extend(
      hip: _stand(4, 34),
      lean: 58,
      head: -20,
      upper: 256,
      bent: 176,
      straight: 258,
      z: 17,
      far: const _Arm.turned(176, 150),
    ),
    kit: [_cable(const Pt(72, 62), end: _End.handle)],
  ),
};

double _wayOf(SidePose q) {
  final d = q.hand(false) - q.elbow(false);
  return atan2(d.x, d.y) / rad;
}

/// A still that takes its place from a pose.
_Still _still(double t, SidePose q, {_Arm? arm}) => _Still(
  t,
  q.hip,
  q.lean,
  head: q.head,
  leg: _Leg(
    q.legs.$1.ankle,
    heel: q.legs.$1.heel,
    toe: q.legs.$1.toe,
    z: q.legs.$1.z,
  ),
  arm:
      arm ??
      _Arm(
        q.arms.$1.grip,
        flat: q.arms.$1.flat,
        upper: q.arms.$1.upper ?? 30,
        fore: q.arms.$1.fore ?? 33,
        z: q.arms.$1.z,
        side: q.arms.$1.side,
      ),
);

const _uprightHit = {_sides: 1.0, _traps: 1.0, _front: 0.4, _biceps: 0.3};
const _burpeeHit = {
  _quads: 1.0,
  _chest: 0.8,
  _glutes: 0.6,
  _front: 0.5,
  _triceps: 0.5,
  _abs: 0.5,
  _calves: 0.4,
};

/// Down to a push-up, back, and a jump that lands [far] ahead.
SidePose Function(double) _burpee(double far) {
  const on = Pt(-4, 0);
  final push = _pushUp();
  return _film([
    _Still(
      0,
      _stand(2, 2) + on,
      0,
      leg: const _Leg(Pt(-4, 8)),
      arm: const _Arm.turned(178, 172),
    ),
    _Still(
      0.18,
      _stand(36, 108) + const Pt(-34, 4),
      66,
      head: -30,
      leg: const _Leg(Pt(-34, 10), heel: 20, toe: 20),
      arm: const _Arm(Pt(10, 4), flat: true, z: 20),
    ),
    _still(0.36, push(0)),
    _still(0.5, push(1)),
    _still(0.64, push(0)),
    _Still(
      0.8,
      _stand(36, 108) + const Pt(-34, 4),
      66,
      head: -30,
      leg: const _Leg(Pt(-34, 10), heel: 20, toe: 20),
      arm: const _Arm(Pt(10, 4), flat: true, z: 20),
    ),
    _Still(
      1,
      Pt(far, 126),
      4,
      leg: const _Leg.turned(176, 190, point: 40),
      arm: const _Arm.turned(24, 10),
    ),
  ]);
}

/// Hands in straps, falling forward with open arms.
final _hungFly = _film([
  _Still(
    0,
    const Pt(-78, 10) + dir(40) * 87,
    40,
    head: -8,
    leg: const _Leg(Pt(-78, 10), heel: 40, toe: 40),
    arm: const _Arm(Pt(30, 92), z: 12),
  ),
  _Still(
    1,
    const Pt(-78, 10) + dir(54) * 87,
    54,
    head: -12,
    leg: const _Leg(Pt(-78, 10), heel: 54, toe: 54),
    arm: const _Arm(Pt(42, 78), z: 62, upper: 16, fore: 18),
  ),
]);

final _hungPlate = _SideKit(
  mid: (g, q) {
    final low = q.hip + const Pt(7, -8);
    g.pen(bar(low, low - const Pt(0, 22), 1.8), g.colors.metal);
  },
  front: (g, q) => g.plate(q.hip + const Pt(8, -36), 13),
  held: (q) => _round(q.hip + const Pt(8, -36), 13),
);

/// A platform under the knees that helps up.
final _liftPad = _SideKit(
  back: (g, q) {
    final k = _nearKnee(q);
    _tower(g, 62, 1, (1 - q.angle) * 20);
    g.pen(bar(k + const Pt(-6, -12), Pt(64, k.y - 12), 4.4), g.colors.frame);
  },
  mid: (g, q) {
    final k = _nearKnee(q);
    g.pen(bar(k + const Pt(-34, -10), k + const Pt(8, -10), 7), g.colors.pad);
  },
  stands: const [Pt(90, 0), Pt(62, 206)],
);

/// The two arms of a fly machine.
final _padArms = _FaceKit(
  back: (g, q) {
    for (final s in const [1.0, -1.0]) {
      final h = q.hand(s);
      g.pen(bar(Pt(s * 24, 148), Pt(h.x + s * 4, 148), 4.4), g.colors.frame);
      g.pen(
        bar(Pt(h.x + s * 4, 148), Pt(h.x + s * 4, h.y - 12), 4.4),
        g.colors.frame,
      );
    }
    g.pen(bar(const Pt(-26, 148), const Pt(26, 148), 5), g.colors.frame);
  },
  front: (g, q) {
    for (final s in const [1.0, -1.0]) {
      final h = q.hand(s);
      g.pen(box(h.x + s * 3 - 2.5, h.y - 13, 5, 26, 2.5), g.colors.gear);
    }
  },
  stands: const [Pt(0, 152)],
);

_FaceKit _pressArms({bool plates = false}) => _Kit(
  back: (g, q) {
    final c = g.colors;
    for (final s in const [1.0, -1.0]) {
      final h = q.hand(s);
      g.pen(bar(Pt(s * 44, 96), Pt(s * 44, h.y), 4.4), c.frame);
      g.pen(bar(Pt(s * 44, 2), Pt(s * 44, 96), 5), c.frame);
      if (plates) {
        g.pen(box(s * 52 - 2.5, h.y - 34, 5, 34), c.gear);
        g.pen(box(s * 57 - 2, h.y - 30, 4, 26), c.gear2);
      }
    }
  },
  front: (g, q) {
    for (final s in const [1.0, -1.0]) {
      final h = q.hand(s);
      g.pen(bar(h - Pt(s * 8, 0), Pt(s * 44, h.y), 3.4), g.colors.metal);
    }
  },
  stands: const [Pt(-60, 0), Pt(60, 170)],
);

/// A dumbbell that hangs on behind the hands.
final _tailBell = _SideKit(
  grip: (g, q) => g.dumbbell(
    q.load + (q.hand(false) - q.elbow(false)).unit * 9,
    90 - _wayOf(q),
  ),
  held: (q) => _round(q.load, 18),
);

final _crusher = _film([
  const _Still(
    0,
    Pt(0, 57),
    -90,
    head: 4,
    leg: _Leg(Pt(36, 8), z: 14),
    arm: _Arm.turned(-6, -2, z: 15),
  ),
  const _Still(
    1,
    Pt(0, 57),
    -90,
    head: 4,
    leg: _Leg(Pt(36, 8), z: 14),
    arm: _Arm.turned(-12, -112, z: 15),
  ),
]);

/// One knee and one hand on a bench, as for rows and kickbacks.
const _benchHip = Pt(0, 88), _benchLean = 78.0;
const _benchLeg = _Leg(Pt(-12, 8)), _benchKnee = _Leg(Pt(-28, 52), heel: 84);
const _benchHand = _Arm(Pt(52, 49), flat: true, side: 1);
final _kickArm = _extend(
  hip: _benchHip,
  lean: _benchLean,
  head: -12,
  upper: 264,
  bent: 184,
  straight: 264,
  leg: _benchLeg,
  leg2: _benchKnee,
  z: 17,
  far: _benchHand,
);
