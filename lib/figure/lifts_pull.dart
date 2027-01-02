part of 'lifts.dart';

const _rowHit = {
  _lats: 1.0,
  _traps: 1.0,
  _rear: 0.5,
  _biceps: 0.4,
  _lower: 0.3,
};
const _seatRowHit = {_lats: 1.0, _traps: 1.0, _rear: 0.5, _biceps: 0.4};
const _pullUpHit = {
  _lats: 1.0,
  _traps: 0.6,
  _rear: 0.5,
  _biceps: 0.4,
  _forearms: 0.4,
};
const _chinHit = {_lats: 1.0, _biceps: 1.0, _traps: 0.5, _forearms: 0.4};
const _rearHit = {_rear: 1.0, _traps: 0.7};
const _shrugHit = {_traps: 1.0, _forearms: 0.3};
const _curlHit = {_biceps: 1.0, _forearms: 0.5};
const _hammerHit = {_biceps: 1.0, _forearms: 0.8};
const _reverseHit = {_forearms: 1.0, _biceps: 0.6};
const _wristHit = {_forearms: 1.0};
const _cleanHit = {
  _quads: 1.0,
  _glutes: 1.0,
  _hams: 0.8,
  _traps: 0.8,
  _lower: 0.5,
  _front: 0.4,
  _calves: 0.4,
};
const _snatchHit = {
  _quads: 1.0,
  _glutes: 1.0,
  _hams: 0.8,
  _traps: 0.8,
  _front: 0.6,
  _sides: 0.6,
  _lower: 0.5,
};
const _thrusterHit = {
  _quads: 1.0,
  _glutes: 1.0,
  _front: 1.0,
  _sides: 0.6,
  _triceps: 0.5,
  _abs: 0.4,
};

// ── Hanging ──

/// Pulling up to a bar with the hands at [x], from [from] to [to] of the way.
FrontPose Function(double) _hangUp({
  double x = 35,
  double from = 0,
  double to = 1,
  double wide = 20.5,
  bool kneel = false,
}) => (q) {
  final p = lerp(from, to, q), hand = Pt(x, 226);
  final y = lerp(226 - 60.5 - 55, 226 - 12 - 50, p);
  final s = Pt(lerp(17.5, wide, p), y + lerp(55, 50.5, p));
  return FrontPose(
    hipY: y,
    shoulder: s,
    elbow: joint(s, hand, 30, 33, x < 18 ? -0.6 : -1),
    grip: hand,
    knee: Pt(9, y - 43.6),
    ankle: kneel ? Pt(8.5, y - 62) : Pt(7.5, y - 86),
    head: lerp(1, 2, p),
    hangs: true,
    angle: p,
  );
};

/// From the side under a bar: the lean and the legs of each still.
const _barAt = Pt(0, 228);
SidePose Function(double) _dangle(
  List<(double t, double lean, double down, _Leg leg, _Leg? leg2)> stills,
) => _film([
  for (final (t, lean, down, leg, leg2) in stills)
    _Still(
      t,
      _barAt + Pt(-down * sin(lean * rad) * 0.25, -down) - dir(lean) * 50,
      lean,
      leg: leg,
      leg2: leg2,
      arm: const _Arm(_barAt, side: -1),
    ),
]);

// ── Rows ──

/// Bent over, hands from hanging to the belly.
SidePose Function(double) _row({
  double lean = 62,
  double thigh = 38,
  double z = 22,
  double x = 11,
  double? floor,
  bool one = false,
}) => (p) {
  final hip = _stand(2, thigh), a = lean - 3 * p;
  final s = _shoulder(hip, a), u = dir(a);
  final belly = hip + u * 29 + Pt(u.y, -u.x) * 14.4;
  final low = floor == null ? _hang(s, x) : Pt(x, floor);
  Arm at(double p) => Arm(
    Pt.mix(low, belly, p),
    z: z,
    shift: Pt(-2.5 * p, 1.2 * p),
    upper: lerp(30, 27, p),
  );
  return _pose(
    p,
    hip,
    a,
    head: -22,
    arm: at(p),
    arm2: one ? _farArm(at(0)) : null,
  );
};

/// One hand on the bench, the other pulls.
final _benchRow = _film([
  const _Still(
    0,
    _benchHip,
    _benchLean,
    head: -12,
    leg: _benchLeg,
    leg2: _benchKnee,
    arm: _Arm.turned(178, 178),
    arm2: _benchHand,
  ),
  const _Still(
    1,
    _benchHip,
    _benchLean - 3,
    head: -12,
    leg: _benchLeg,
    leg2: _benchKnee,
    arm: _Arm.turned(266, 186, upper: 28),
    arm2: _benchHand,
  ),
]);

/// Lying with the chest on a pad that leans by [lean].
SidePose Function(double) _prone({
  double lean = 52,
  Pt hip = const Pt(0, 60),
  required _Arm from,
  required _Arm to,
  double head = -6,
}) => _film([
  for (final (t, arm) in [(0.0, from), (1.0, to)])
    _Still(
      t,
      hip,
      lean,
      head: head,
      leg: _Leg(Pt(hip.x - 62, 12), heel: 40, toe: 40),
      arm: arm,
    ),
]);

/// Sitting on a low bench with the feet against a plate.
SidePose Function(double) _seatedRow({
  bool one = false,
  double high = 0,
  double z = 9,
}) => _film([
  _Still(
    0,
    const Pt(0, 44),
    20,
    head: -12,
    leg: const _Leg(Pt(68, 32), heel: -72),
    arm: _Arm(Pt(74, 80 + high), z: z),
    arm2: one ? const _Arm(Pt(40, 50)) : null,
  ),
  _Still(
    1,
    const Pt(0, 44),
    -5,
    leg: const _Leg(Pt(68, 32), heel: -72),
    arm: _Arm(Pt(15, 70 + high * 0.4), z: z, upper: 28, fore: 31),
    arm2: one ? const _Arm(Pt(40, 50)) : null,
  ),
]);
final _rowBench = [
  _bench(from: -26, to: 44, top: 31.5),
  _SideKit(
    back: (g, _) {
      g.pen(bar(const Pt(78, 16), const Pt(84, 50), 5), g.colors.pad2);
      g.pen(bar(const Pt(30, 4), const Pt(104, 4), 4), g.colors.frame);
    },
  ),
];

/// Sitting at a machine and pulling to the chest.
SidePose Function(double) _machineRow({
  double from = 0,
  double to = 0,
  double low = -14,
}) => _film([
  _Still(
    0,
    const Pt(0, 57),
    6,
    leg: const _Leg(Pt(40, 8)),
    arm: _Arm(Pt(62, 96 + from), z: 20),
  ),
  _Still(
    1,
    const Pt(0, 57),
    2,
    leg: const _Leg(Pt(40, 8)),
    arm: _Arm(Pt(16, 104 + low + to), z: 22, upper: 27, fore: 30),
  ),
]);
final _chestPad = _SideKit(
  back: (g, q) =>
      g.pen(bar(const Pt(26, 3), Pt(26, q.hip.y + 30), 5), g.colors.frame),
  mid: (g, q) => g.pen(box(20, q.hip.y + 12, 8, 36, 4), g.colors.pad),
);

/// Under a low bar or straps, straight from the heels up.
SidePose Function(double) _hungRow({
  required Pt grip,
  required double from,
  required double to,
  double feet = 92,
}) => (p) {
  final a = lerp(from, to, p);
  final ankle = Pt(feet, 9);
  final hip = ankle + dir(a) * 87;
  return _pose(
    p,
    hip,
    a,
    head: 10,
    leg: Leg(ankle, heel: a * 0.9),
    arm: Arm(grip, side: -1, z: 20, upper: lerp(30, 27, p)),
  );
};

// ── Rear delts, traps ──

/// Arms that open to the sides with the chest down.
SidePose Function(double) _openBack(Pt hip, double lean, Leg leg) => (p) {
  final s = _shoulder(hip, lean);
  final a = lerp(6, 76, p) * rad;
  return _pose(
    p,
    hip,
    lean,
    head: -14,
    leg: leg,
    arm: Arm(
      s + Pt(4, -58 * cos(a) - 3),
      z: 17 + 52 * sin(a),
      upper: lerp(30, 15, p),
      fore: lerp(32, 13, p),
      side: -1,
    ),
  );
};

final _faceShrug = _faces([
  _Face.stand(0, const _Arm.turned(172, 176)),
  _Face.stand(
    1,
    const _Arm.turned(173, 176),
    shoulder: const Pt(18.6, 56.5),
    head: -1.5,
  ),
]);

// ── Curls ──

/// A still elbow and a hand that comes up.
SidePose Function(double) _curl({
  Pt? hip,
  double lean = 0,
  double head = 0,
  _Leg leg = const _Leg(_foot, z: 11),
  _Leg? leg2,
  double upper = 176,
  double? top,
  double from = 166,
  double to = 38,
  double z = 17,
  double short = 30,
  _Arm? far,
}) => _film([
  _Still(
    0,
    hip ?? _stand(2, 2),
    lean,
    head: head,
    leg: leg,
    leg2: leg2,
    arm: _Arm.turned(upper, from, z: z, upper: short),
    arm2: far,
  ),
  _Still(
    1,
    hip ?? _stand(2, 2),
    lean,
    head: head,
    leg: leg,
    leg2: leg2,
    arm: _Arm.turned(top ?? upper - 6, to, z: z, upper: short),
    arm2: far,
  ),
]);
final _standCurl = _curl();
final _bothCurl = _curl(z: 12);

final _preach = _curl(
  hip: const Pt(0, 52),
  lean: 16,
  leg: const _Leg(Pt(34, 8)),
  upper: 132,
  top: 132,
  from: 136,
  to: 14,
  z: 11,
);
final _preachPad = _SideKit(
  back: (g, q) {
    g.pen(bar(const Pt(40, 3), const Pt(40, 72), 5), g.colors.frame);
    g.pen(box(-22, 1, 84, 4.4, 2.2), g.colors.frame);
    g.pen(bar(const Pt(2, 30), const Pt(2, 3), 5), g.colors.frame);
  },
  mid: (g, q) {
    final e = q.elbow(false), s = q.shoulder;
    final d = (e - s).unit, n = d.front;
    g.pen(bar(s + d * 12 - n * 9, s + d * 42 - n * 9, 10), g.colors.pad);
    g.pen(box(q.hip.x - 15, q.hip.y - 21, 28, 8, 4), g.colors.pad);
  },
);

/// Forearms on the thighs, only the hands move.
SidePose Function(double) _wrists(double from, double to) => _film([
  _Still(
    0,
    const Pt(0, 57),
    34,
    head: -6,
    leg: const _Leg(Pt(44, 8)),
    arm: _Arm.turned(172, from, upper: 27, z: 14),
  ),
  _Still(
    1,
    const Pt(0, 57),
    34,
    head: -6,
    leg: const _Leg(Pt(44, 8)),
    arm: _Arm.turned(172, to, upper: 27, z: 14),
  ),
]);

// ── The fast lifts ──

_Still _dipUnder(double t, {double deep = 1}) {
  final q = _squat(
    up: 48,
    ahead: 13,
    deep: deep,
    arm: (s, load, p) => Arm(load),
  )(1);
  return _Still(
    t,
    q.hip,
    q.lean,
    head: q.head,
    arm: _Arm(q.load, z: 20, upper: 27, fore: 27, side: 0.9),
  );
}

_Still _rackedAt(double t) => _Still(
  t,
  _stand(1, 2),
  -2,
  arm: const _Arm(Pt(14, 143), z: 20, upper: 27, fore: 27, side: 0.9),
);
_Still _overAt(double t, {double deep = 0}) {
  final q = _squat(
    up: 108,
    ahead: -3,
    deep: deep,
    arm: (s, load, p) => Arm(load),
  )(1);
  return _Still(
    t,
    q.hip,
    q.lean,
    head: q.head,
    arm: _Arm(q.load, z: 30, upper: 29, fore: 31),
  );
}

List<_Still> _squeeze(List<_Still> stills, double from, double to) => [
  for (final s in stills)
    _Still(
      lerp(from, to, s.t),
      s.hip,
      s.lean,
      head: s.head,
      leg: s.leg,
      leg2: s.leg2,
      arm: s.arm,
      arm2: s.arm2,
    ),
];

/// The pull from the floor, or from the hips, in the first part of a lift.
List<_Still> _drawn(double until, {bool hang = false}) => hang
    ? [
        _Still(
          0,
          _stand(10, 24),
          26,
          head: -10,
          arm: const _Arm(Pt(12, 72), z: 22),
        ),
        _Still(
          until * 0.5,
          _stand(10, 18),
          12,
          head: -6,
          arm: const _Arm(Pt(13, 84), z: 22),
        ),
        _high(until),
      ]
    : [..._squeeze(_pulled, 0, until * 1.3), _high(until)];

const _fastUp = (1.6, 0.5, 1.5, 0.5);

/// One hand lifts from the floor or the hips to over the head.
SidePose Function(double) _oneUp({bool floor = true}) => _film([
  _Still(
    0,
    _stand(floor ? 12 : 4, floor ? 76 : 44),
    floor ? 58 : 58,
    head: -28,
    arm: _Arm(Pt(floor ? 9 : -8, floor ? 24 : 50), z: 8),
    arm2: const _Arm.turned(176, 150),
  ),
  _Still(
    0.5,
    _onToes(11, 26) + const Pt(0, 87),
    -3,
    leg: _Leg(_onToes(11, 26), heel: 26, toe: 26),
    arm: const _Arm(Pt(20, 148), z: 17, upper: 23, fore: 28),
    arm2: const _Arm.turned(200, 170),
  ),
  _Still(
    1,
    _stand(2, 3),
    0,
    arm: const _Arm.turned(4, 2),
    arm2: const _Arm.turned(196, 170),
  ),
]);

/// Walking on the spot, both hands at the sides.
SidePose Function(double) _walk({
  double reach = 32,
  _Arm arm = const _Arm.turned(180, 178),
  _Arm? far,
  double lean = 2,
  double high = 0,
}) => _film([
  for (final (t, a) in const [(0.0, 1.0), (0.5, 0.0), (1.0, -1.0)])
    _Still(
      t,
      Pt(0, a == 0 ? 95 : 90),
      lean,
      leg: _gait(a, reach, high),
      leg2: _gait(a == 0 ? 0.001 : -a, reach, high),
      arm: arm,
      arm2: far,
    ),
]);

_Leg _gait(double a, double reach, double high) => a > 0.5
    ? _Leg(Pt(reach, 9), heel: -12)
    : a < -0.5
    ? _Leg(Pt(-reach, 14), heel: 34, toe: 30)
    : a == 0
    ? const _Leg(Pt(0, 8))
    : _Leg(Pt(-8, 24 + high), heel: 24);

final _pullLifts = <String, Lift>{
  // ── Pull-ups ──
  'wide_pull_up': _lift(
    _pullUpHit,
    _hangUp(x: 52),
    behind: true,
    kit: [_crossbar(70)],
  ),
  'weighted_pull_up': _lift(
    _pullUpHit,
    _hangUp(),
    behind: true,
    kit: [_crossbar(), _hungDisc],
  ),
  'assisted_pull_up': _lift(
    _pullUpHit,
    _hangUp(kneel: true),
    behind: true,
    kit: [_crossbar(), _kneeLift],
  ),
  'band_pull_up': _lift(
    _pullUpHit,
    _hangUp(),
    behind: true,
    kit: [
      _crossbar(),
      _FaceKit(
        back: (g, q) {
          final foot = Pt(0, q.hipY - 96);
          for (final s in const [1.0, -1.0]) {
            g.pen(bar(Pt(s * 4, 225), foot + Pt(s * 5, 0), 2.6), g.colors.gear);
          }
          g.pen(
            bar(foot + const Pt(-6, 0), foot + const Pt(6, 0), 3),
            g.colors.gear,
          );
        },
      ),
    ],
  ),
  'chin_up': _lift(
    _chinHit,
    _hangUp(x: 17, wide: 19),
    behind: true,
    kit: [_crossbar()],
  ),
  'weighted_chin_up': _lift(
    _chinHit,
    _hangUp(x: 17, wide: 19),
    behind: true,
    kit: [_crossbar(), _hungDisc],
  ),
  'assisted_chin_up': _lift(
    _chinHit,
    _hangUp(x: 17, wide: 19, kneel: true),
    behind: true,
    kit: [_crossbar(), _kneeLift],
  ),
  'negative_pull_up': _lift(
    _pullUpHit,
    _hangUp(from: 1, to: 0),
    behind: true,
    effort: Effort.back,
    tempo: (3.6, 0.3, 0.8, 0.4),
    tell: 0.3,
    kit: [_crossbar()],
  ),
  'scapular_pull_up': _lift(
    const {_lats: 0.8, _traps: 1},
    _hangUp(to: 0.16),
    behind: true,
    kit: [_crossbar()],
  ),
  'ring_pull_up': _lift(
    _pullUpHit,
    _hangUp(x: 27),
    behind: true,
    kit: [
      _FaceKit(
        back: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.ring(Pt(s * 27, 224));
            g.pen(box(s * 27 - 1, 236, 2, 34), g.colors.metal);
          }
        },
        held: (_) => const [Pt(0, 262)],
      ),
    ],
  ),
  'kipping_pull_up': _lift(
    _pullUpHit,
    _dangle(const [
      (0, 18, 60, _Leg.turned(208, 222, point: 30), null),
      (0.45, -18, 60, _Leg.turned(140, 158, point: 30), null),
      (1, 6, 12, _Leg.turned(196, 210, point: 30), null),
    ]),
    tempo: (1.1, 0.2, 1.1, 0.1),
    tell: 0.45,
    kit: [_rig(_barAt)],
  ),
  'sternum_pull_up': _lift(
    _pullUpHit,
    _dangle(const [
      (0, -4, 60, _Leg.turned(178, 184, point: 30), null),
      (1, -48, 20, _Leg.turned(160, 176, point: 30), null),
    ]),
    kit: [_rig(_barAt)],
  ),
  'muscle_up': _lift(
    {..._pullUpHit, _chest: 0.8, _triceps: 0.8},
    _film([
      const _Still(
        0,
        Pt(-4, 118),
        2,
        leg: _Leg.turned(176, 186, point: 30),
        arm: _Arm(Pt(0, 228)),
      ),
      const _Still(
        0.5,
        Pt(-18, 168),
        14,
        leg: _Leg.turned(162, 180, point: 30),
        arm: _Arm(Pt(0, 228), upper: 27, fore: 29),
      ),
      const _Still(
        0.72,
        Pt(-14, 204),
        32,
        leg: _Leg.turned(170, 186, point: 30),
        arm: _Arm(Pt(0, 228), upper: 27, fore: 29),
      ),
      const _Still(
        1,
        Pt(-9, 238),
        6,
        leg: _Leg.turned(182, 188, point: 30),
        arm: _Arm(Pt(0, 228)),
      ),
    ]),
    tempo: (1.8, 0.5, 1.9, 0.5),
    tell: 1,
    kit: [_rig(_barAt)],
  ),
  'dead_hang': _lift(
    const {_forearms: 1, _lats: 0.5, _traps: 0.4},
    _hangUp(to: 0.04),
    behind: true,
    effort: Effort.hold,
    kit: [_crossbar()],
  ),
  'front_lever': _lift(
    const {_lats: 1, _abs: 1, _rear: 0.4, _triceps: 0.3},
    _lever3,
    effort: Effort.hold,
    kit: [_rig(_barAt)],
  ),
  'front_lever_raise': _lift(
    const {_lats: 1, _abs: 1, _rear: 0.4, _triceps: 0.3},
    _lever3,
    kit: [_rig(_barAt)],
  ),

  // ── Pulldowns ──
  'wide_pulldown': _lift(
    _pullUpHit,
    _sitPull(46),
    behind: true,
    tell: 0.75,
    kit: [_station(48)],
  ),
  'close_grip_pulldown': _lift(
    _pullUpHit,
    _sitPull(10, low: 104),
    behind: true,
    tell: 0.75,
    kit: [_station(12, bent: false)],
  ),
  'reverse_grip_pulldown': _lift(
    _chinHit,
    _sitPull(20, low: 104),
    behind: true,
    tell: 0.75,
    kit: [_station(30, bent: false)],
  ),
  'single_arm_pulldown': _lift(
    _pullUpHit,
    (p) {
      final q = _sitPull(24, low: 108)(p), low = _sitPull(24)(0);
      return FrontPose(
        hipY: q.hipY,
        shoulder: q.shoulder,
        elbow: q.elbow,
        grip: q.grip,
        head: q.head,
        shadow: 40,
        left: FrontPose(
          hipY: q.hipY,
          shoulder: q.shoulder,
          elbow: low.shoulder + dir(150) * 28,
          grip: low.shoulder + dir(150) * 28 + dir(196) * 27,
        ),
      );
    },
    behind: true,
    tell: 0.75,
    kit: [
      _FaceKit(
        back: (g, q) {
          _pulldown(0.1, bent: false)(g, _bare(q));
          g.pen(bar(const Pt(0, 205), q.grip, 1.4), g.colors.metal);
          g.pen(
            bar(q.grip - const Pt(7, 0), q.grip + const Pt(7, 0), 3),
            g.colors.metal,
          );
        },
        seat: _pulldownSeat,
        stands: const [Pt(0, 218)],
      ),
    ],
  ),
  'machine_pulldown': _lift(
    _pullUpHit,
    _sitPull(30),
    behind: true,
    tell: 0.75,
    kit: [
      _FaceKit(
        back: (g, q) {
          _pulldown(0.1, bent: false)(g, _bare(q));
          for (final s in const [1.0, -1.0]) {
            g.pen(
              bar(Pt(s * 8, 200), q.hand(s) + Pt(s * 9, 0), 4.4),
              g.colors.frame,
            );
            g.pen(
              bar(q.hand(s) - Pt(s * 7, 0), q.hand(s) + Pt(s * 9, 0), 3.4),
              g.colors.metal,
            );
          }
        },
        seat: _pulldownSeat,
        stands: const [Pt(0, 218)],
      ),
    ],
  ),
  'vertical_traction': _lift(
    _pullUpHit,
    _sitPull(24, low: 102),
    behind: true,
    tell: 0.75,
    kit: [
      _FaceKit(
        back: (g, q) {
          _pulldown(0.1, bent: false)(g, _bare(q));
          for (final s in const [1.0, -1.0]) {
            g.pen(bar(Pt(s * 44, 2), Pt(s * 44, 200), 4.4), g.colors.frame);
            g.pen(bar(Pt(s * 44, 200), q.hand(s), 4), g.colors.frame);
            g.pen(
              bar(q.hand(s) - const Pt(0, 8), q.hand(s) + const Pt(0, 8), 3.4),
              g.colors.metal,
            );
          }
        },
        seat: _pulldownSeat,
        stands: const [Pt(0, 218), Pt(48, 0), Pt(-48, 0)],
      ),
    ],
  ),
  'band_pulldown': _lift(
    _pullUpHit,
    _kneelPull,
    tell: 0.6,
    kit: [_rig(const Pt(22, 224)), _band(const Pt(22, 222))],
  ),
  'straight_arm_pulldown': _lift(
    const {_lats: 1, _triceps: 0.4, _rear: 0.4},
    _straightPull,
    tell: 0.4,
    kit: [_cable(const Pt(62, 200))],
  ),
  'rope_straight_arm_pulldown': _lift(
    const {_lats: 1, _triceps: 0.4, _rear: 0.4},
    _straightPull,
    tell: 0.4,
    kit: [_cable(const Pt(62, 200), end: _End.rope)],
  ),
  'machine_pullover': _lift(
    const {_lats: 1, _chest: 0.4, _triceps: 0.4},
    _film([
      const _Still(
        0,
        Pt(0, 57),
        -6,
        leg: _seatLeg,
        arm: _Arm.turned(28, 6, z: 20),
      ),
      const _Still(
        1,
        Pt(0, 57),
        -2,
        leg: _seatLeg,
        arm: _Arm.turned(152, 120, z: 20),
      ),
    ]),
    tell: 0.4,
    kit: [
      _seat(),
      _stack(-66),
      _SideKit(
        back: (g, q) {
          final s = q.shoulder;
          g.pen(bar(Pt(s.x - 24, 3), Pt(s.x - 24, s.y), 4.4), g.colors.frame);
          g.pen(bar(Pt(s.x - 24, s.y), s, 4.4), g.colors.frame);
          g.pen(bar(deep(s, -22), deep(q.load, -22), 4), g.colors.frame);
        },
        grip: (g, q) => g.pen(
          bar(deep(q.load, -20), deep(q.load, 24), 3.4),
          g.colors.metal,
        ),
      ),
    ],
  ),

  // ── Rows ──
  'dumbbell_row': _lift(
    _rowHit,
    _benchRow,
    kit: [_bench(from: -58, to: 92, top: 46), _bells(both: false)],
  ),
  'bent_over_dumbbell_row': _lift(_rowHit, _row(), kit: [_bells(across: true)]),
  'smith_row': _lift(_rowHit, _row(), kit: [_smith(11)]),
  'band_row': _lift(_rowHit, _row(), kit: [_band(const Pt(9, 2))]),
  'pendlay_row': _lift(
    _rowHit,
    _row(lean: 78, thigh: 46, floor: 23.5, x: 18),
    tempo: (0.8, 0.3, 1.2, 0.7),
    kit: [_bar()],
  ),
  't_bar_row': _lift(
    _rowHit,
    _row(lean: 56, x: 20, z: 7),
    kit: [_landmine(const Pt(-96, 4), plate: -18, past: 34)],
  ),
  'chest_supported_t_bar_row': _lift(
    _seatRowHit,
    _prone(
      from: const _Arm.turned(168, 166, z: 20),
      to: const _Arm.turned(232, 166, upper: 27, z: 22),
    ),
    kit: [
      _rest(),
      _SideKit(
        back: (g, q) {
          const pivot = Pt(-40, 22);
          g.pen(bar(pivot, q.hand(true), 4), g.colors.frame);
          g.plate(q.hand(true) + const Pt(17, 4), 15);
        },
        grip: (g, q) =>
            g.pen(bar(deep(q.load, -6), deep(q.load, 26), 3), g.colors.metal),
        held: (q) => _round(q.hand(true) + const Pt(20, 4), 16),
      ),
    ],
  ),
  'landmine_row': _lift(
    _rowHit,
    _row(lean: 58, x: 20, z: 7),
    kit: [_landmine(const Pt(-96, 4), plate: -18, past: 34)],
  ),
  'meadows_row': _lift(
    _rowHit,
    _film([
      _Still(
        0,
        _stand(6, 44),
        66,
        head: -18,
        leg: const _Leg(Pt(-34, 12), heel: 24, toe: 24),
        leg2: const _Leg(Pt(24, 8)),
        arm: const _Arm.turned(178, 178),
        arm2: const _Arm(Pt(38, 62)),
      ),
      _Still(
        1,
        _stand(6, 44),
        62,
        head: -18,
        leg: const _Leg(Pt(-34, 12), heel: 24, toe: 24),
        leg2: const _Leg(Pt(24, 8)),
        arm: const _Arm.turned(250, 182, upper: 28),
        arm2: const _Arm(Pt(38, 62)),
      ),
    ]),
    kit: [_landmine(const Pt(150, 4), plate: 20)],
  ),
  'seal_row': _lift(
    _seatRowHit,
    _sealed,
    kit: [_bench(from: -52, to: 62, top: 74), _bar(0.8)],
  ),
  'dumbbell_seal_row': _lift(
    _seatRowHit,
    _sealed,
    kit: [_bench(from: -52, to: 62, top: 74), _bells()],
  ),
  'chest_supported_row': _lift(
    _seatRowHit,
    _prone(
      from: const _Arm.turned(180, 180),
      to: const _Arm.turned(246, 184, upper: 28),
    ),
    kit: [_rest(), _bells()],
  ),
  'gorilla_row': _lift(
    _rowHit,
    _row(lean: 72, thigh: 56, floor: 33, x: 20, z: 17, one: true),
    kit: [_kettle(way: 180, both: true)],
  ),
  'renegade_row': _lift(
    {..._rowHit, _abs: 0.6, _chest: 0.3},
    _film([
      _still(
        0,
        _pushUp(top: 62)(0),
        arm: const _Arm(Pt(-3, 9), side: -1, z: 20),
      ),
      _Still(
        1,
        _pushUp(top: 62)(0).hip,
        _pushUp(top: 62)(0).lean,
        head: -8,
        leg: _still(0, _pushUp(top: 62)(0)).leg,
        arm: const _Arm.turned(262, 186, upper: 28),
        arm2: const _Arm(Pt(-3, 9), side: -1),
      ),
    ]),
    kit: [_bells()],
  ),
  'seated_row': _lift(
    _seatRowHit,
    _seatedRow(),
    kit: [
      ..._rowBench,
      _cable(const Pt(112, 74), end: _End.rope, away: 12),
    ],
  ),
  'bar_seated_row': _lift(
    _seatRowHit,
    _seatedRow(z: 20),
    kit: [..._rowBench, _cable(const Pt(112, 74), away: 12)],
  ),
  'wide_seated_row': _lift(
    {..._seatRowHit, _rear: 0.8},
    _seatedRow(z: 30, high: 14),
    kit: [..._rowBench, _cable(const Pt(112, 82), away: 12)],
  ),
  'single_arm_cable_row': _lift(
    _seatRowHit,
    _seatedRow(one: true, z: 17),
    kit: [
      ..._rowBench,
      _cable(const Pt(112, 74), end: _End.handle, away: 12),
    ],
  ),
  'machine_row': _lift(
    _seatRowHit,
    _machineRow(),
    kit: [
      _seat(high: 0),
      _chestPad,
      _lever(const Pt(66, 34), stack: 80, side: 1),
    ],
  ),
  'iso_lateral_row': _lift(
    _seatRowHit,
    _machineRow(),
    kit: [
      _seat(high: 0),
      _chestPad,
      _lever(const Pt(66, 180)),
      _armPlate(const Pt(66, 180)),
    ],
  ),
  'iso_lateral_high_row': _lift(
    _seatRowHit,
    _machineRow(from: 62, to: 12),
    kit: [
      _seat(high: 0),
      _chestPad,
      _lever(const Pt(70, 196)),
      _armPlate(const Pt(70, 196)),
    ],
  ),
  'iso_lateral_low_row': _lift(
    _seatRowHit,
    _machineRow(from: -22, to: -10),
    kit: [
      _seat(high: 0),
      _chestPad,
      _lever(const Pt(66, 20)),
      _armPlate(const Pt(66, 20)),
    ],
  ),
  'inverted_row': _lift(
    {..._seatRowHit, _abs: 0.3},
    _hungRow(grip: const Pt(-34, 104), from: -74, to: -58),
    kit: [_rig(const Pt(-34, 104))],
  ),
  'suspension_row': _lift(
    {..._seatRowHit, _abs: 0.3},
    _hungRow(grip: const Pt(20, 118), from: -44, to: -28, feet: 60),
    kit: [_straps(const Pt(30, 226))],
  ),
  'squat_row': _lift(
    {..._seatRowHit, _quads: 0.8, _glutes: 0.8},
    _film([
      _Still(
        0,
        _stand(30, 92),
        24,
        head: -14,
        arm: const _Arm(Pt(66, 92), z: 9),
      ),
      _Still(
        1,
        _stand(2, 3),
        -4,
        arm: const _Arm(Pt(16, 116), z: 11, upper: 27, fore: 30),
      ),
    ]),
    kit: [_cable(const Pt(104, 92), end: _End.rope, away: 12)],
  ),

  // ── Rear shoulders and traps ──
  'rear_delt': _lift(
    _rearHit,
    _openBack(_stand(2, 42), 72, const Leg(_foot)),
    tell: 0.55,
    kit: [_bells()],
  ),
  'chest_supported_rear_delt': _lift(
    _rearHit,
    _openBack(const Pt(0, 60), 52, const Leg(Pt(-62, 12), heel: 40, toe: 40)),
    tell: 0.55,
    kit: [_rest(), _bells()],
  ),
  'cable_rear_delt': _lift(
    _rearHit,
    _faces([
      _Face.stand(0, const _Arm(Pt(-4, 146), side: 1, upper: 16, fore: 24)),
      _Face.stand(1, const _Arm.turned(94, 88)),
    ]),
    behind: true,
    kit: [_towers(150, cross: true)],
  ),
  'single_arm_cable_rear_delt': _lift(
    _rearHit,
    _faces([
      _Face.stand(
        0,
        const _Arm(Pt(-4, 146), side: 1, upper: 16, fore: 24),
        arm2: _akimbo,
      ),
      _Face.stand(1, const _Arm.turned(94, 88), arm2: _akimbo),
    ]),
    behind: true,
    kit: [_towers(150, one: true, cross: true)],
  ),
  'machine_rear_delt': _lift(
    _rearHit,
    _faces([
      _Face.sit(0, const _Arm(Pt(9, 106), side: 1, upper: 17, fore: 24)),
      _Face.sit(1, const _Arm.turned(94, 84)),
    ]),
    behind: true,
    kit: [_stool(), _padArms],
  ),
  'face_pull': _lift(
    _rearHit,
    _film([
      _Still(
        0,
        _stand(2, 4),
        2,
        leg: const _Leg(Pt(10, 8)),
        leg2: const _Leg(Pt(-20, 11), heel: 16, toe: 16),
        arm: const _Arm(Pt(62, 156), z: 8),
      ),
      _Still(
        1,
        _stand(2, 4),
        -3,
        leg: const _Leg(Pt(10, 8)),
        leg2: const _Leg(Pt(-20, 11), heel: 16, toe: 16),
        arm: const _Arm(Pt(18, 163), z: 26, upper: 20, fore: 24, side: -1),
      ),
    ]),
    kit: [_cable(const Pt(104, 168), end: _End.rope, away: 12)],
  ),
  'band_pull_apart': _lift(
    _rearHit,
    _faces([
      _Face.stand(0, const _Arm(Pt(12, 142), side: 1, upper: 14, fore: 18)),
      _Face.stand(1, const _Arm.turned(92, 88)),
    ]),
    behind: true,
    kit: [
      _FaceKit(
        back: (g, q) => g.pen(bar(q.hand(-1), q.hand(1), 3), g.colors.gear),
      ),
    ],
  ),
  'chest_supported_y_raise': _lift(
    const {_traps: 1, _rear: 0.8, _sides: 0.6},
    _prone(
      from: const _Arm.turned(178, 176),
      to: const _Arm.turned(44, 42, z: 30),
    ),
    kit: [_rest(), _bells()],
  ),
  'cable_y_raise': _lift(
    const {_traps: 1, _sides: 1, _rear: 0.6},
    _wings(from: 14, to: 148, bent: 4),
    behind: true,
    kit: [_towers(16, cross: true)],
  ),
  'shrug': _lift(_shrugHit, _faceShrug, behind: true, kit: [_pair()]),
  'barbell_shrug': _lift(
    _shrugHit,
    _faceShrug,
    behind: true,
    kit: [_wideBehind],
  ),
  'smith_shrug': _lift(
    _shrugHit,
    _faceShrug,
    behind: true,
    kit: [_smithWide()],
  ),
  'cable_shrug': _lift(_shrugHit, _sideShrug, kit: [_cable(const Pt(56, 20))]),
  'machine_shrug': _lift(
    _shrugHit,
    _faceShrug,
    behind: true,
    kit: [
      _FaceKit(
        back: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.pen(box(s * 52 - 2.4, 0, 4.8, 130), g.colors.frame);
            g.pen(box(s * 50 - 6, q.hand(1).y - 22, 5, 44), g.colors.gear);
          }
          g.pen(box(-58, 0, 116, 4), g.colors.frame);
        },
        front: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.pen(
              bar(q.hand(s) - Pt(s * 6, 0), Pt(s * 52, q.hand(s).y), 3.2),
              g.colors.metal,
            );
          }
        },
        stands: const [Pt(-60, 0), Pt(60, 132)],
      ),
    ],
  ),
  'jump_shrug': _lift(
    {..._shrugHit, _calves: 0.6, _glutes: 0.6, _quads: 0.5},
    _film([
      ..._squeeze(_drawn(1, hang: true).take(2).toList(), 0, 1).map((s) => s),
      const _Still(
        1,
        Pt(4, 116),
        -4,
        leg: _Leg.turned(178, 186, point: 42),
        arm: _Arm.turned(178, 176, z: 22),
      ),
    ]),
    tempo: (1, 0.1, 1, 0.4),
    kit: [_bar()],
  ),

  // ── Biceps ──
  'barbell_curl': _lift(_curlHit, _standCurl, tell: 0.62, kit: [_bar(0.6)]),
  'ez_bar_curl': _lift(_curlHit, _bothCurl, tell: 0.62, kit: [_bar(0.5)]),
  'curl_21s': _lift(
    _curlHit,
    _standCurl,
    tempo: (0.7, 0.1, 0.8, 0.1),
    tell: 0.5,
    kit: [_bar(0.5)],
  ),
  'cable_curl': _lift(
    _curlHit,
    _bothCurl,
    tell: 0.62,
    kit: [_cable(const Pt(52, 20))],
  ),
  'rope_cable_curl': _lift(
    _hammerHit,
    _bothCurl,
    tell: 0.62,
    kit: [_cable(const Pt(52, 20), end: _End.rope)],
  ),
  'single_arm_cable_curl': _lift(
    _curlHit,
    _curl(far: const _Arm.turned(176, 160)),
    tell: 0.62,
    kit: [_cable(const Pt(52, 20), end: _End.handle)],
  ),
  'behind_back_cable_curl': _lift(
    _curlHit,
    _curl(
      upper: 204,
      top: 200,
      from: 200,
      to: 52,
      far: const _Arm.turned(176, 160),
    ),
    tell: 0.5,
    kit: [_cable(const Pt(-60, 20), side: -1, end: _End.handle)],
  ),
  'overhead_cable_curl': _lift(
    _curlHit,
    _faces([
      _Face.stand(0, const _Arm.turned(86, 84)),
      _Face.stand(1, const _Arm.turned(82, -54, fore: 30)),
    ]),
    tell: 0.5,
    kit: [_towers(168)],
  ),
  'machine_curl': _lift(
    _curlHit,
    _preach,
    tell: 0.5,
    kit: [
      _preachPad,
      _stack(84, 1),
      _SideKit(
        back: (g, q) => g.pen(
          bar(deep(q.elbow(false), -17), deep(q.load, -17), 4),
          g.colors.frame,
        ),
        grip: (g, q) =>
            g.pen(bar(deep(q.load, -8), deep(q.load, 22), 3.4), g.colors.metal),
      ),
    ],
  ),
  'suspension_curl': _lift(
    _curlHit,
    _film([
      _Still(
        0,
        const Pt(50, 9) + dir(-46) * 87,
        -46,
        leg: const _Leg(Pt(50, 9), heel: -42),
        arm: const _Arm(Pt(18, 122), z: 15),
      ),
      _Still(
        1,
        const Pt(50, 9) + dir(-30) * 87,
        -30,
        leg: const _Leg(Pt(50, 9), heel: -28),
        arm: const _Arm(Pt(8, 148), z: 15, side: -1),
      ),
    ]),
    tell: 0.5,
    kit: [_straps(const Pt(40, 226))],
  ),
  'band_curl': _lift(
    _hammerHit,
    _standCurl,
    tell: 0.62,
    kit: [_band(const Pt(9, 2))],
  ),
  'plate_curl': _lift(_curlHit, _bothCurl, tell: 0.62, kit: [_disc(14, 6)]),
  'kettlebell_curl': _lift(
    _curlHit,
    _standCurl,
    tell: 0.5,
    kit: [_kettle(way: 180, both: true)],
  ),
  'hammer_curl': _lift(_hammerHit, _standCurl, tell: 0.62, kit: [_bells()]),
  'band_hammer_curl': _lift(
    _hammerHit,
    _standCurl,
    tell: 0.62,
    kit: [_band(const Pt(9, 2))],
  ),
  'cable_hammer_curl': _lift(
    _hammerHit,
    _bothCurl,
    tell: 0.62,
    kit: [_cable(const Pt(52, 20), end: _End.rope)],
  ),
  'cross_body_hammer_curl': _lift(
    _hammerHit,
    _crossCurl,
    tell: 0.62,
    kit: [_bells()],
  ),
  'pinwheel_curl': _lift(_hammerHit, _crossCurl, tell: 0.62, kit: [_bells()]),
  'zottman_curl': _lift(
    _hammerHit,
    _standCurl,
    tell: 0.62,
    kit: [_bells(across: true)],
  ),
  'waiter_curl': _lift(_curlHit, _bothCurl, tell: 0.62, kit: [_oneBell()]),
  'drag_curl': _lift(
    _curlHit,
    _film([
      _Still(0, _stand(2, 2), 0, arm: const _Arm(Pt(14, 84), z: 15)),
      _Still(
        1,
        _stand(2, 2),
        2,
        arm: const _Arm(Pt(18, 124), z: 15, upper: 29, fore: 31),
      ),
    ]),
    kit: [_bar(0.6)],
  ),
  'concentration_curl': _lift(
    _curlHit,
    _concentrated,
    tell: 0.55,
    kit: [_seat(high: 0), _bells(across: true, both: false)],
  ),
  'reverse_concentration_curl': _lift(
    _reverseHit,
    _concentrated,
    tell: 0.55,
    kit: [_seat(high: 0), _bells(across: true, both: false)],
  ),
  'incline_curl': _lift(
    _curlHit,
    _leanCurl,
    tell: 0.5,
    kit: [_inclinePad, _bells(across: true)],
  ),
  'incline_hammer_curl': _lift(
    _hammerHit,
    _leanCurl,
    tell: 0.5,
    kit: [_inclinePad, _bells()],
  ),
  'preacher_curl': _lift(
    _curlHit,
    _preach,
    tell: 0.5,
    kit: [_preachPad, _bar(0.5)],
  ),
  'dumbbell_preacher_curl': _lift(
    _curlHit,
    _preach,
    tell: 0.5,
    kit: [_preachPad, _bells(across: true, both: false)],
  ),
  'spider_curl': _lift(_curlHit, _spider, tell: 0.5, kit: [_rest(), _bar(0.5)]),
  'dumbbell_spider_curl': _lift(
    _curlHit,
    _spider,
    tell: 0.5,
    kit: [_rest(), _bells(across: true)],
  ),
  'reverse_curl': _lift(_reverseHit, _standCurl, tell: 0.62, kit: [_bar(0.5)]),
  'dumbbell_reverse_curl': _lift(
    _reverseHit,
    _standCurl,
    tell: 0.62,
    kit: [_bells(across: true)],
  ),
  'cable_reverse_curl': _lift(
    _reverseHit,
    _bothCurl,
    tell: 0.62,
    kit: [_cable(const Pt(52, 20))],
  ),
  'barbell_wrist_curl': _lift(
    _wristHit,
    _wrists(108, 80),
    kit: [_seat(high: 0), _bar(0.5)],
  ),
  'dumbbell_wrist_curl': _lift(
    _wristHit,
    _wrists(108, 80),
    kit: [_seat(high: 0), _bells(across: true)],
  ),
  'barbell_wrist_extension': _lift(
    _wristHit,
    _wrists(112, 84),
    kit: [_seat(high: 0), _bar(0.5)],
  ),
  'dumbbell_wrist_extension': _lift(
    _wristHit,
    _wrists(112, 84),
    kit: [_seat(high: 0), _bells(across: true)],
  ),
  'behind_back_wrist_curl': _lift(
    _wristHit,
    _film([
      _Still(0, _stand(2, 2), 0, arm: const _Arm.turned(194, 190, z: 18)),
      _Still(1, _stand(2, 2), 0, arm: const _Arm.turned(200, 212, z: 18)),
    ]),
    kit: [_bar(0.6)],
  ),
  'wrist_roller': _lift(
    _wristHit,
    _film([
      _Still(0, _stand(2, 2), -1, arm: const _Arm.turned(96, 88, z: 14)),
      _Still(1, _stand(2, 2), -1, arm: const _Arm.turned(94, 86, z: 14)),
    ]),
    kit: [
      _SideKit(
        midFar: (g, q) =>
            g.pen(bar(deep(q.load, -26), deep(q.load, 20), 4), g.colors.metal),
        grip: (g, q) {
          final low = Pt(q.load.x, lerp(28, 104, q.angle));
          g.pen(bar(q.load, low, 1.5), g.colors.metal);
          g.plate(low - const Pt(0, 10), 12);
        },
        held: (q) => [Pt(q.load.x + 13, 10)],
      ),
    ],
  ),

  // ── Fast lifts ──
  'clean': _lift(
    _cleanHit,
    _film([..._drawn(0.45), _dipUnder(0.62), _rackedAt(1)]),
    tempo: (2.2, 0.5, 1.6, 0.5),
    tell: 0.62,
    kit: [_bar()],
  ),
  'power_clean': _lift(
    _cleanHit,
    _film([..._drawn(0.55), _dipUnder(0.74, deep: 0.4), _rackedAt(1)]),
    tempo: _fastUp,
    tell: 0.55,
    kit: [_bar()],
  ),
  'hang_clean': _lift(
    _cleanHit,
    _film([..._drawn(0.45, hang: true), _dipUnder(0.66), _rackedAt(1)]),
    tempo: _fastUp,
    tell: 0.66,
    kit: [_bar()],
  ),
  'clean_pull': _lift(
    _cleanHit,
    _film([
      ..._squeeze(_pulled, 0, 1),
      _Still(
        1,
        _onToes(11, 32) + const Pt(0, 87),
        -4,
        leg: _Leg(_onToes(11, 32), heel: 32, toe: 32),
        arm: const _Arm.turned(178, 174, z: 22),
      ),
    ]),
    tempo: (1.3, 0.2, 1.3, 0.5),
    tell: 0.3,
    kit: [_bar()],
  ),
  'clean_and_press': _lift(
    {..._cleanHit, _front: 1, _triceps: 0.5},
    _film([
      ..._drawn(0.34),
      _dipUnder(0.46, deep: 0.4),
      _rackedAt(0.62),
      _overAt(1),
    ]),
    tempo: (2.4, 0.5, 1.9, 0.5),
    tell: 0.34,
    kit: [_bar()],
  ),
  'clean_and_jerk': _lift(
    {..._cleanHit, _front: 1, _triceps: 0.5},
    _film([
      ..._drawn(0.3),
      _dipUnder(0.42),
      _rackedAt(0.6),
      _split(0.82),
      _overAt(1),
    ]),
    tempo: (3, 0.5, 1.9, 0.5),
    tell: 0.82,
    kit: [_bar()],
  ),
  'split_jerk': _lift(
    _thrusterHit,
    _film([_rackedAt(0), _dipUnder(0.3, deep: 0.25), _split(0.66), _overAt(1)]),
    tempo: (1.4, 0.5, 1.5, 0.4),
    tell: 0.66,
    kit: [_bar()],
  ),
  'press_under': _lift(
    _snatchHit,
    _film([
      _Still(
        0,
        _stand(2, 4),
        0,
        arm: const _Arm(Pt(6, 156), z: 30, upper: 22, fore: 24),
      ),
      _overAt(1, deep: 1),
    ]),
    tempo: (1, 0.5, 1.4, 0.4),
    kit: [_bar()],
  ),
  'snatch': _lift(
    _snatchHit,
    _film([..._drawn(0.45), _overAt(0.66, deep: 1), _overAt(1)]),
    tempo: (2.2, 0.5, 1.8, 0.5),
    tell: 0.66,
    kit: [_bar()],
  ),
  'power_snatch': _lift(
    _snatchHit,
    _film([..._drawn(0.5), _overAt(0.74, deep: 0.35), _overAt(1)]),
    tempo: _fastUp,
    tell: 0.74,
    kit: [_bar()],
  ),
  'hang_snatch': _lift(
    _snatchHit,
    _film([..._drawn(0.45, hang: true), _overAt(0.68, deep: 1), _overAt(1)]),
    tempo: _fastUp,
    tell: 0.68,
    kit: [_bar()],
  ),
  'dumbbell_snatch': _lift(
    _snatchHit,
    _oneUp(),
    tempo: _fastUp,
    tell: 0.5,
    kit: [_bells(across: true, both: false)],
  ),
  'kettlebell_snatch': _lift(
    _snatchHit,
    _oneUp(floor: false),
    tempo: _fastUp,
    tell: 0.5,
    kit: [_ballOver()],
  ),
  'kettlebell_clean': _lift(
    _cleanHit,
    _film([
      _Still(
        0,
        _stand(4, 46),
        58,
        head: -26,
        arm: const _Arm(Pt(-4, 52), z: 8),
        arm2: const _Arm.turned(176, 150),
      ),
      _Still(
        0.55,
        _onToes(11, 14) + const Pt(0, 87),
        0,
        leg: _Leg(_onToes(11, 14), heel: 14, toe: 14),
        arm: const _Arm(Pt(24, 112), z: 14),
        arm2: const _Arm.turned(190, 170),
      ),
      _Still(
        1,
        _stand(2, 3),
        0,
        arm: const _Arm(Pt(16, 142), z: 14, upper: 27, fore: 28),
        arm2: const _Arm.turned(182, 170),
      ),
    ]),
    tempo: _fastUp,
    tell: 0,
    kit: [_ballOver()],
  ),
  'kettlebell_high_pull': _lift(
    {..._cleanHit, _sides: 0.6},
    _film([
      _Still(
        0,
        _stand(10, 78),
        50,
        head: -24,
        arm: const _Arm(Pt(10, 34), z: 7),
      ),
      _Still(
        1,
        _stand(2, 2),
        -2,
        arm: const _Arm(Pt(18, 142), z: 7, upper: 23, fore: 28),
      ),
    ]),
    tempo: (0.9, 0.2, 1.1, 0.2),
    kit: [_kettle(way: 180)],
  ),
  'thruster': _lift(
    _thrusterHit,
    _film([_dipUnder(0), _rackedAt(0.55), _overAt(1)]),
    tempo: (1.5, 0.35, 1.6, 0.2),
    tell: 0,
    kit: [_bar()],
  ),
  'kettlebell_thruster': _lift(
    _thrusterHit,
    _film([_dipUnder(0), _rackedAt(0.55), _overAt(1)]),
    tempo: (1.5, 0.35, 1.6, 0.2),
    tell: 0,
    kit: [_ballOver(both: true)],
  ),
  'wall_ball': _lift(
    _thrusterHit,
    _film([
      _dipUnder(0),
      _rackedAt(0.45),
      _Still(
        1,
        _onToes(11, 20) + const Pt(0, 87),
        0,
        head: -14,
        leg: _Leg(_onToes(11, 20), heel: 20, toe: 20),
        arm: const _Arm.turned(24, 16, z: 9),
      ),
    ]),
    tempo: (1, 0.1, 1.2, 0.1),
    tell: 0,
    kit: [
      _wall(86),
      _SideKit(
        midFar: (g, q) {
          final off = ease((q.angle - 0.6) / 0.4);
          final at = q.load + Pt(lerp(8, 30, off), lerp(4, 46, off));
          g.pen(disc(at, 13), g.colors.gear);
          g.pen(disc(at + const Pt(-2, 2), 8), g.colors.gear2);
        },
        held: (q) => q.angle > 0.6
            ? [q.load + const Pt(44, 60)]
            : _round(q.load + const Pt(8, 4), 13),
      ),
    ],
  ),
  'landmine_squat_press': _lift(
    _thrusterHit,
    _film([
      _Still(
        0,
        _stand(32, 96),
        26,
        head: -18,
        arm: const _Arm(Pt(30, 88), z: 7, upper: 27, fore: 28),
      ),
      _Still(
        0.55,
        _stand(3, 3),
        4,
        arm: const _Arm(Pt(24, 138), z: 7, upper: 27, fore: 28),
      ),
      _Still(1, _stand(4, 2), 10, arm: const _Arm(Pt(48, 186), z: 7)),
    ]),
    tempo: (1.5, 0.35, 1.6, 0.3),
    tell: 0,
    kit: [_landmine(const Pt(150, 4))],
  ),
  'turkish_get_up': _lift(
    const {
      _abs: 1,
      _front: 1,
      _glutes: 0.8,
      _obliques: 0.8,
      _quads: 0.6,
      _triceps: 0.4,
    },
    _film([
      const _Still(
        0,
        Pt(0, 12.5),
        -90,
        head: 6,
        leg: _Leg(Pt(38, 8)),
        leg2: _Leg.turned(90, 90),
        arm: _Arm.turned(0, 0),
        arm2: _Arm.turned(-112, -104),
      ),
      const _Still(
        0.3,
        Pt(0, 16),
        -44,
        head: 4,
        leg: _Leg(Pt(38, 8)),
        leg2: _Leg.turned(92, 90),
        arm: _Arm.turned(0, 0),
        arm2: _Arm(Pt(-52, 4), side: -1),
      ),
      const _Still(
        0.4,
        Pt(2, 48),
        -40,
        head: 2,
        leg: _Leg(Pt(38, 8)),
        leg2: _Leg.turned(92, 180),
        arm: _Arm.turned(0, 0),
        arm2: _Arm(Pt(-44, 4), side: -1),
      ),
      const _Still(
        0.48,
        Pt(3, 46),
        -34,
        leg: _Leg(Pt(39, 8)),
        leg2: _Leg.turned(96, 235),
        arm: _Arm.turned(0, 0),
        arm2: _Arm(Pt(-40, 4), side: -1),
      ),
      const _Still(
        0.58,
        Pt(4, 44),
        -28,
        leg: _Leg(Pt(40, 8)),
        leg2: _Leg.turned(152, 268, point: 60),
        arm: _Arm.turned(0, 0),
        arm2: _Arm(Pt(-36, 4), side: -1),
      ),
      const _Still(
        0.78,
        Pt(0, 54),
        0,
        leg: _Leg(Pt(42, 8)),
        leg2: _Leg(Pt(-36, 20), heel: 60, toe: 60),
        arm: _Arm.turned(0, 0),
        arm2: _Arm.turned(186, 170),
      ),
      const _Still(
        1,
        Pt(38, 95),
        0,
        leg: _Leg(Pt(42, 8)),
        leg2: _Leg(Pt(36, 8)),
        arm: _Arm.turned(0, 0),
        arm2: _Arm.turned(182, 170),
      ),
    ]),
    tempo: (5, 0.6, 5, 0.6),
    tell: 0.3,
    kit: [
      _SideKit(
        grip: (g, q) => g.kettlebell(q.hand(false), 250),
        held: (q) => _round(q.hand(false), 20),
      ),
    ],
  ),

  // ── Carried, pushed and dragged ──
  'farmers_walk': _lift(
    const {_forearms: 1, _traps: 1, _abs: 0.5, _quads: 0.4, _glutes: 0.4},
    _walk(),
    tempo: (0.7, 0.05, 0.7, 0.05),
    tell: 0,
    kit: [_bells()],
  ),
  'suitcase_carry': _lift(
    const {_obliques: 1, _forearms: 1, _traps: 0.6, _abs: 0.5},
    _walk(far: const _Arm.turned(170, 150)),
    tempo: (0.7, 0.05, 0.7, 0.05),
    tell: 0,
    kit: [_bells(both: false)],
  ),
  'sled_push': _lift(
    const {_quads: 1, _glutes: 1, _calves: 0.6, _hams: 0.4, _triceps: 0.3},
    _film([
      for (final (t, a) in const [(0.0, true), (1.0, false)])
        _Still(
          t,
          const Pt(0, 76),
          58,
          head: -26,
          leg: a
              ? const _Leg(Pt(22, 10), heel: 18, toe: 18)
              : const _Leg(Pt(-62, 18), heel: 52, toe: 50),
          leg2: a
              ? const _Leg(Pt(-62, 18), heel: 52, toe: 50)
              : const _Leg(Pt(22, 10), heel: 18, toe: 18),
          arm: const _Arm(Pt(92, 74)),
        ),
    ]),
    tempo: (0.6, 0.08, 0.6, 0.08),
    tell: 0,
    kit: [_sled((q) => 92)],
  ),
  'sled_pull': _lift(
    const {_lats: 1, _hams: 1, _glutes: 0.6, _biceps: 0.5, _quads: 0.5},
    _film([
      _Still(
        0,
        _stand(14, 60),
        24,
        head: -14,
        leg: const _Leg(Pt(12, 8)),
        leg2: const _Leg(Pt(-18, 8)),
        arm: const _Arm(Pt(62, 84)),
      ),
      _Still(
        1,
        _stand(8, 46),
        -6,
        leg: const _Leg(Pt(12, 8)),
        leg2: const _Leg(Pt(-18, 8)),
        arm: const _Arm(Pt(18, 92), upper: 28, fore: 31),
      ),
    ]),
    kit: [
      _sled((q) => lerp(134, 112, q.angle)),
      _SideKit(
        back: (g, q) => g.pen(
          bar(q.load, Pt(lerp(136, 114, q.angle), 40), 2.4),
          g.colors.metal,
        ),
        held: (q) => const [Pt(150, 40)],
      ),
    ],
  ),
};

// ── Parts that only these need ──

const _lower3 = _Leg.turned(178, 182, point: 30);
final _lever3 = _film([
  const _Still(0, Pt(-2, 117), 2, leg: _lower3, arm: _Arm(_barAt)),
  const _Still(
    1,
    Pt(40, 172),
    -86,
    head: 6,
    leg: _Leg.turned(92, 92, point: 30),
    arm: _Arm(_barAt),
  ),
]);

final _hungDisc = _FaceKit(
  front: (g, q) {
    final y = q.hipY - 34;
    g.pen(box(-0.8, y, 1.6, 24), g.colors.metal);
    g.plate(Pt(0, y - 6), 14);
  },
);
final _kneeLift = _FaceKit(
  back: (g, q) {
    g.pen(box(-5, 2, 10, 190), g.colors.frame);
    g.pen(box(-30, 0, 60, 5), g.colors.frame);
  },
  seat: (g, q) => g.pen(box(-22, q.hipY - 56, 44, 8, 4), g.colors.pad),
);

/// Sitting under a bar and pulling it down to the chest.
FrontPose Function(double) _sitPull(double x, {double low = 107}) => (p) {
  const y = 52.0;
  final s = Pt(lerp(17.5, 20.5, p), y + lerp(55, 50, p));
  final up = s.y + sqrt(max(0, 61.5 * 61.5 - (x - s.x) * (x - s.x)));
  final hand = Pt(x, lerp(up, low, p));
  return FrontPose(
    hipY: y,
    shoulder: s,
    elbow: joint(s, hand, 30, 33, x < 18 ? -0.7 : -1),
    grip: hand,
    shadow: 40,
    head: lerp(1, 2, p),
    angle: p,
  );
};

_FaceKit _station(double half, {bool bent = true}) => _Kit(
  back: _pulldown(half, bent: bent),
  seat: _pulldownSeat,
  held: (q) => [Pt(half + 9, q.grip.y), Pt(-half - 9, q.grip.y)],
  stands: const [Pt(0, 218)],
);

/// The same pose with nothing to pull, for stations with another handle.
FrontPose _bare(FrontPose q) => FrontPose(
  hipY: q.hipY,
  shoulder: q.shoulder,
  elbow: q.elbow,
  grip: const Pt(0, 198),
);

final _kneelPull = _film([
  _kneelTall(0, 2, const _Arm(Pt(24, 168), z: 20)),
  _kneelTall(1, 2, const _Arm(Pt(17, 112), z: 24, upper: 27, fore: 30)),
]);

final _straightPull = _film([
  _Still(
    0,
    _stand(4, 22),
    30,
    head: -12,
    arm: const _Arm.turned(52, 48, z: 12),
  ),
  _Still(
    1,
    _stand(4, 16),
    18,
    head: -8,
    arm: const _Arm.turned(168, 160, z: 12),
  ),
]);

final _sealed = _film([
  const _Still(
    0,
    Pt(0, 87),
    90,
    head: -6,
    leg: _Leg.turned(268, 266, point: 30),
    arm: _Arm.turned(180, 180, z: 22),
  ),
  const _Still(
    1,
    Pt(0, 87),
    90,
    head: -6,
    leg: _Leg.turned(268, 266, point: 30),
    arm: _Arm.turned(262, 184, upper: 27, z: 24),
  ),
]);

_SideKit _armPlate(Pt pivot) => _Kit(
  back: (g, q) =>
      g.plate(deep(Pt.mix(pivot, q.load, 0.5), -22) + const Pt(8, 0), 16),
  held: (q) => _round(Pt.mix(pivot, q.load, 0.5) + const Pt(14, 1), 16),
);

final _wideBehind = _FaceKit(
  back: (g, q) => g.barbellWide(q.grip.y, 78),
  held: (q) => [Pt(78, q.grip.y + 22), Pt(-78, q.grip.y - 22)],
);

final _sideShrug = (double p) {
  final hip = _stand(2, 2);
  return SidePose(
    hip: hip,
    lean: 0,
    legs: _both(const Leg(_foot)),
    arms: _both(Arm(Pt(10, lerp(84, 91, p)), z: 15, shift: Pt(0, 7 * p))),
    load: Pt(10, lerp(84, 91, p)),
    angle: p,
  );
};

final _crossCurl = _film([
  _Still(
    0,
    _stand(2, 2),
    0,
    arm: const _Arm.turned(176, 166),
    arm2: const _Arm.turned(176, 166),
  ),
  _Still(
    1,
    _stand(2, 2),
    0,
    arm: const _Arm.turned(168, 34, z: -4, fore: 30),
    arm2: const _Arm.turned(176, 166),
  ),
]);

final _concentrated = _curl(
  hip: const Pt(0, 57),
  lean: 46,
  head: 4,
  leg: const _Leg(Pt(44, 8), z: 14),
  upper: 176,
  top: 176,
  from: 178,
  to: 46,
  z: 12,
  short: 29,
  far: const _Arm(Pt(38, 62)),
);

final _leanCurl = _curl(
  hip: const Pt(0, 57),
  lean: -42,
  head: 8,
  leg: const _Leg(Pt(40, 8), z: 14),
  upper: 184,
  top: 180,
  from: 178,
  to: 46,
);

final _spider = _prone(
  from: const _Arm.turned(178, 176, z: 14),
  to: const _Arm.turned(174, 44, z: 14),
);

/// Legs apart under a bar overhead.
_Still _split(double t) => _Still(
  t,
  const Pt(2, 74),
  0,
  leg: const _Leg(Pt(42, 8)),
  leg2: const _Leg(Pt(-46, 18), heel: 50, toe: 50),
  arm: const _Arm(Pt(4, 185), z: 26),
);

/// A kettlebell that swings over to the back of the forearm on its way up.
_SideKit _ballOver({bool both = false}) {
  double way(SidePose q, bool far) {
    final d = q.hand(far) - q.elbow(far);
    final up = clamp01((d.unit.y + 0.2) / 0.9);
    return lerp(180, 215, up);
  }

  return _Kit(
    midFar: !both
        ? null
        : (g, q) => g.kettlebell(q.hand(true), way(q, true), dim: true),
    grip: (g, q) => g.kettlebell(q.hand(false), way(q, false)),
    held: (q) => _round(q.hand(false) + dir(way(q, false)) * 12, 11),
  );
}
