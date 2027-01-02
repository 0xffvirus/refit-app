part of 'lifts.dart';

const _crunchHit = {_abs: 1.0, _obliques: 0.4};
const _twistHit = {_obliques: 1.0, _abs: 0.8};
const _raiseHit = {_abs: 1.0, _obliques: 0.3, _quads: 0.3};
const _holdHit = {_abs: 1.0, _obliques: 0.5, _front: 0.4, _glutes: 0.3};
const _runHit = {
  _quads: 1.0,
  _calves: 1.0,
  _hams: 0.8,
  _glutes: 0.8,
  _abs: 0.3,
};
const _rideHit = {_quads: 1.0, _glutes: 0.8, _hams: 0.5, _calves: 0.5};
const _rowErgHit = {
  _quads: 1.0,
  _lats: 1.0,
  _glutes: 0.6,
  _hams: 0.6,
  _traps: 0.6,
  _biceps: 0.5,
  _lower: 0.5,
};

// ── On the back ──

const _flatHip = Pt(0, 12.5), _bent = _Leg(Pt(42, 8), z: 10);
const _flatArms = _Arm.turned(98, 92, z: 22);

/// Hands beside the head, or on a weight at the chest, for a back at [lean].
_Arm _ears(double lean) =>
    _Arm.turned(lean + 57, lean - 75, upper: 26, fore: 23, z: 15);
_Arm _hugged(double lean) =>
    _Arm.turned(lean + 150, lean + 30, upper: 25, fore: 23, z: 9);

_Still _lain(
  double t,
  double lean, {
  Pt hip = _flatHip,
  double head = 8,
  _Leg leg = _bent,
  _Leg? leg2,
  _Arm? arm,
  _Arm? arm2,
}) => _Still(
  t,
  hip,
  lean,
  head: head,
  leg: leg,
  leg2: leg2,
  arm: arm ?? _ears(lean),
  arm2: arm2,
);

/// From flat to [top], with the hands at the head.
SidePose Function(double) _curlUp(
  double top, {
  bool held = false,
  _Leg leg = _bent,
  Pt hip = _flatHip,
  double from = -90,
}) => _film([
  for (final (t, a) in [(0.0, from), (1.0, top)])
    _lain(
      t,
      a,
      hip: hip,
      head: t == 0 ? 6 : 16,
      leg: leg,
      arm: held ? _hugged(a) : null,
    ),
]);

final _downBench = _curlUp(
  -58,
  hip: _declineHip,
  from: _declineLean,
  leg: const _Leg(Pt(46, 30), heel: -30, z: 12),
);
final _downBenchHeld = _curlUp(
  -58,
  hip: _declineHip,
  from: _declineLean,
  held: true,
  leg: const _Leg(Pt(46, 30), heel: -30, z: 12),
);

/// Both legs, one after the other.
SidePose Function(double) _swap(
  _Leg a,
  _Leg b, {
  double lean = -66,
  _Arm? arm,
  Pt hip = _flatHip,
}) => _film([
  _lain(0, lean, hip: hip, head: 14, leg: a, leg2: b, arm: arm),
  _lain(1, lean, hip: hip, head: 14, leg: b, leg2: a, arm: arm),
]);

/// What both hands hold, between them.
_SideKit _heldPlate(double r) => _Kit(
  midFar: (g, q) => g.plate((q.hand(false) + q.hand(true)) * 0.5, r),
  held: (q) => _round((q.hand(false) + q.hand(true)) * 0.5, r),
);

SidePose Function(double) _russian = _film([
  for (final (t, z, x) in const [(0.0, 40.0, 4.0), (1.0, -40.0, 20.0)])
    _lain(
      t,
      -36,
      hip: const Pt(0, 13),
      head: 10,
      leg: const _Leg.turned(52, 112),
      arm: _Arm(Pt(x, 40), z: z, upper: 26, fore: 27),
      arm2: _Arm(Pt(x, 40), z: -z, upper: 26, fore: 27),
    ),
]);

// ── Hanging and on bars ──

_Leg _hung(double thigh, double shin) => _Leg.turned(thigh, shin, point: 20);

final _chairBars = _SideKit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(box(-34, 0, 6, 196), c.frame);
    pen(box(-46, 0, 76, 4.4, 2.2), c.frame);
    pen(box(-28, 112, 9, 60, 4), c.pad);
    pen(bar(const Pt(-32, 118), const Pt(34, 118), 6), c.pad2);
  },
  grip: (g, _) {
    g.pen(bar(const Pt(-22, 112), const Pt(28, 112), 7), g.colors.pad);
    g.pen(bar(const Pt(28, 112), const Pt(29, 126), 3.4), g.colors.metal);
  },
  stands: const [Pt(-46, 0), Pt(38, 198)],
);
SidePose Function(double) _inChair(_Leg top) => _film([
  for (final (t, leg) in [(0.0, _hung(177, 183)), (1.0, top)])
    _Still(t, const Pt(-4, 100), 0, leg: leg, arm: const _Arm.turned(174, 84)),
]);

// ── On hands ──

SidePose _plankAt(double y) => _pushUp(top: y)(0);
const _onElbow = _Arm.turned(180, 90, upper: 30, fore: 31);
const _onHand = _Arm(Pt(-4.5, 3), flat: true, fore: 26, z: 20);

// ── Running ──

/// One step: from the near foot ahead to the far foot ahead.
SidePose Function(double) _run({
  double lean = 8,
  double ahead = 30,
  double behind = 42,
  double kick = 32,
  double swing = 46,
  double knee = 24,
  double bent = 84,
}) => _film([
  for (final (t, a) in const [(0.0, 1.0), (0.5, 0.0), (1.0, -1.0)])
    _Still(
      t,
      Pt(0, a == 0 ? 95 : 91),
      lean,
      head: -lean * 0.5,
      leg: _runLeg(a, ahead, behind, kick, knee),
      leg2: _runLeg(a == 0 ? 0.01 : -a, ahead, behind, kick, knee),
      arm: _Arm.turned(
        184 + swing * a,
        184 + swing * a - bent,
        upper: 29,
        fore: 30,
      ),
      arm2: _Arm.turned(
        184 - swing * a,
        184 - swing * a - bent,
        upper: 29,
        fore: 30,
      ),
    ),
]);

_Leg _runLeg(double a, double ahead, double behind, double kick, double knee) =>
    a > 0.5
    ? _Leg(Pt(ahead, 10), heel: -14)
    : a < -0.5
    ? _Leg(Pt(-behind, 8 + kick), heel: 30 + kick, toe: kick > 20 ? 0 : 24)
    : a == 0
    ? const _Leg(Pt(0, 8))
    : _Leg(Pt(-10, 18 + knee), heel: 20 + knee);

/// Knees up, one after the other.
SidePose Function(double) _marching({double hop = 0}) => _film([
  for (final (t, a) in const [(0.0, true), (1.0, false)])
    _Still(
      t,
      Pt(0, 95 + hop),
      -2,
      leg: a
          ? const _Leg.turned(82, 184)
          : _Leg(Pt(0, 8 + hop), heel: hop * 2, toe: hop),
      leg2: a
          ? _Leg(Pt(0, 8 + hop), heel: hop * 2, toe: hop)
          : const _Leg.turned(82, 184),
      arm: a ? const _Arm.turned(214, 124) : const _Arm.turned(150, 48),
      arm2: a ? const _Arm.turned(150, 48) : const _Arm.turned(214, 124),
    ),
]);

final _belt = _SideKit(
  back: (g, _) {
    final pen = g.pen, c = g.colors;
    pen(bar(const Pt(62, -4), const Pt(74, 112), 5), c.frame);
    pen(bar(const Pt(72, 104), const Pt(44, 100), 4), c.frame);
    pen(box(66, 106, 9, 24, 3), c.gear);
  },
  midFar: (g, _) {
    g.pen(box(-72, -11, 142, 10, 5), g.colors.gear);
    g.pen(box(-64, -3, 126, 3, 1.5), g.colors.gear3);
  },
  stands: const [Pt(-72, -12), Pt(78, 132)],
);

// ── Machines that go round ──

Pt _pedal(Pt at, double r, double p, bool far, [double tall = 1]) {
  // shortcut: the pedals go half a turn and back, because a pose only knows
  // how far it is; give it the time to let them go round.
  final a = lerp(20, 200, p) + (far ? 180 : 0);
  return at + Pt(sin(a * rad) * r, cos(a * rad) * r * tall);
}

/// Sitting on a bike with its pedals around [crank].
SidePose Function(double) _ride({
  Pt hip = const Pt(-16, 104),
  double lean = 30,
  Pt crank = const Pt(12, 36),
  Pt hands = const Pt(54, 118),
  double pull = 0,
  double heel = 0,
}) => (p) {
  Leg leg(bool far) {
    final at = _pedal(crank, 16, p, far);
    return Leg(at + const Pt(-7, 9).turned(heel), heel: heel);
  }

  final d = Pt((p - 0.5) * pull, 0);
  return _pose(
    p,
    hip,
    lean,
    head: -lean * 0.5,
    leg: leg(false),
    leg2: leg(true),
    arm: Arm(hands + d),
    arm2: Arm(hands - d),
  );
};

/// The frame of a bike around [crank], with its wheel [wheel] wide.
_SideKit _bike({
  Pt crank = const Pt(12, 36),
  Pt wheel = const Pt(58, 30),
  double r = 20,
  double top = 112,
  bool fan = false,
  bool poles = false,
  bool saddle = true,
}) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(box(-34, 0, wheel.x + 58, 4.4, 2.2), c.frame);
    pen(bar(Pt(-12, 3), Pt(q.hip.x - 2, q.hip.y - 20), 5), c.frame);
    pen(bar(Pt(-10, 22), crank, 5), c.frame);
    pen(bar(crank, wheel + const Pt(0, 6), 5), c.frame);
    pen(bar(Pt(wheel.x, 3), Pt(wheel.x - 6, top), 5), c.frame);
    pen(disc(wheel, r), c.gear);
    pen(disc(wheel, r - 4), fan ? c.gear3 : c.gear2);
    for (var i = 0; fan && i < 6; i++) {
      final d = dir(i * 30 + q.angle * 120) * (r - 4);
      pen(bar(wheel - d, wheel + d, 1.6), c.gear);
    }
    pen(disc(wheel, 4), c.metal);
    pen(bar(crank, _pedal(crank, 16, q.angle, true), 3), c.metal2);
    if (poles) {
      pen(bar(Pt(wheel.x - 20, 40), q.hand(true), 3.4), c.metal2);
    } else if (saddle) {
      pen(bar(Pt(wheel.x - 6, top), q.hand(true), 3.4), c.metal2);
    }
  },
  mid: (g, q) {
    if (!saddle) return;
    final h = q.hip;
    g.pen(box(h.x - 15, h.y - 20, 29, 7, 3.5), g.colors.pad);
  },
  grip: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(disc(crank, 6), c.gear2);
    final at = _pedal(crank, 16, q.angle, false);
    pen(bar(crank, at, 3.4), c.metal);
    pen(bar(at - const Pt(8, 0), at + const Pt(8, 0), 3), c.gear2);
    if (!saddle) return;
    pen(
      bar(
        poles ? Pt(wheel.x - 20, 40) : Pt(wheel.x - 6, top),
        q.hand(false) + const Pt(2, 3),
        3.4,
      ),
      c.metal,
    );
  },
  held: (_) => _round(wheel, r),
  stands: [Pt(-36, 0), Pt(wheel.x + 24, 0), Pt(wheel.x, top + 4)],
);

final _coreLifts = <String, Lift>{
  // ── Crunches ──
  'crunch': _lift(_crunchHit, _curlUp(-60)),
  'weighted_crunch': _lift(
    _crunchHit,
    _curlUp(-60, held: true),
    kit: [_ballast(38, 17, 13)],
  ),
  'machine_crunch': _lift(
    _crunchHit,
    _film([
      for (final (t, a) in const [(0.0, -6.0), (1.0, 38.0)])
        _Still(
          t,
          const Pt(0, 57),
          a,
          head: 6,
          leg: _seatLeg,
          arm: _Arm.turned(a + 84, a - 30, upper: 27, fore: 26, z: 20),
        ),
    ]),
    kit: [
      _seat(high: 0),
      _stack(-62),
      _SideKit(
        back: (g, q) {
          final hinge = q.hip + const Pt(-20, 6);
          final top = _onTorso(q, 84, -18);
          g.pen(bar(Pt(hinge.x, 3), hinge, 5), g.colors.frame);
          g.pen(bar(hinge, top, 4.6), g.colors.frame);
          g.pen(bar(top, q.hand(true), 3.6), g.colors.frame);
        },
        mid: (g, q) => g.pen(
          bar(_onTorso(q, 24, -17), _onTorso(q, 62, -17), 8),
          g.colors.pad,
        ),
        held: (q) => [_onTorso(q, 88, -20)],
      ),
    ],
  ),
  'cable_crunch': _lift(
    _crunchHit,
    _film([
      _kneelTall(
        0,
        -10,
        const _Arm.turned(40, -30, upper: 25, fore: 25, z: 10),
        lean: 24,
        head: 6,
      ),
      _kneelTall(
        1,
        -24,
        const _Arm.turned(122, 52, upper: 25, fore: 25, z: 10),
        lean: 104,
        head: 16,
      ),
    ]),
    tell: 0.5,
    kit: [_cable(const Pt(72, 196), end: _End.rope)],
  ),
  'decline_crunch': _lift(_crunchHit, _downBench, kit: [_declinePad]),
  'weighted_decline_crunch': _lift(
    _crunchHit,
    _downBenchHeld,
    kit: [_declinePad, _ballast(38, 17, 13)],
  ),
  'reverse_crunch': _lift(
    _crunchHit,
    _film([
      _lain(0, -90, leg: const _Leg.turned(14, 100), arm: _flatArms),
      _lain(
        1,
        -112,
        hip: const Pt(-3.6, 31),
        head: 22,
        leg: const _Leg.turned(-48, 42),
        arm: const _Arm(Pt(8, 6), z: 22),
      ),
    ]),
  ),
  'oblique_crunch': _lift(
    _twistHit,
    _film([
      _lain(0, -90, arm2: const _Arm.turned(98, 92)),
      _lain(
        1,
        -60,
        head: 18,
        arm: const _Arm.turned(20, -70, upper: 22, fore: 23),
        arm2: const _Arm.turned(110, 96),
      ),
    ]),
  ),
  'elbow_to_knee': _lift(
    _twistHit,
    _film([
      _lain(0, -90, leg: const _Leg(Pt(24, 54), z: 14, heel: -60), leg2: _bent),
      _lain(
        1,
        -54,
        head: 14,
        leg: const _Leg(Pt(20, 56), z: 14, heel: -60),
        leg2: _bent,
        arm2: const _Arm.turned(44, -96, upper: 27, fore: 25),
      ),
    ]),
  ),
  'bicycle_crunch': _lift(
    _twistHit,
    _swap(const _Leg.turned(4, 104), const _Leg.turned(80, 82, point: 30)),
    tempo: (0.9, 0.15, 0.9, 0.15),
  ),
  'raised_bicycle_crunch': _lift(
    _twistHit,
    _swap(const _Leg.turned(-10, 92), const _Leg.turned(46, 50, point: 30)),
    tempo: (0.9, 0.15, 0.9, 0.15),
  ),
  'sit_up': _lift(_raiseHit, _curlUp(-4), tell: 0.7),
  'weighted_sit_up': _lift(
    _raiseHit,
    _curlUp(-4, held: true),
    tell: 0.7,
    kit: [_ballast(38, 17, 13)],
  ),
  'jackknife_sit_up': _lift(
    _raiseHit,
    _film([
      _lain(
        0,
        -90,
        leg: const _Leg.turned(86, 86, point: 40),
        arm: const _Arm.turned(-86, -88),
      ),
      _lain(
        1,
        -34,
        leg: const _Leg.turned(34, 122, point: 20),
        arm: const _Arm.turned(96, 92),
      ),
    ]),
  ),
  'v_up': _lift(
    _raiseHit,
    _film([
      _lain(
        0,
        -90,
        leg: const _Leg.turned(86, 86, point: 40),
        arm: const _Arm.turned(-86, -88),
      ),
      _lain(
        1,
        -42,
        leg: const _Leg.turned(38, 38, point: 40),
        arm: const _Arm.turned(62, 62),
      ),
    ]),
  ),
  'toe_touch': _lift(
    _crunchHit,
    _film([
      _lain(
        0,
        -90,
        leg: const _Leg.turned(4, 4, point: 10),
        arm: const _Arm.turned(4, 4),
      ),
      _lain(
        1,
        -58,
        head: 14,
        leg: const _Leg.turned(4, 4, point: 10),
        arm: const _Arm.turned(32, 30),
      ),
    ]),
  ),
  'heel_taps': _lift(
    _twistHit,
    _film([
      _lain(
        0,
        -70,
        head: 14,
        leg: const _Leg(Pt(36, 8), z: 10),
        arm: const _Arm(Pt(22, 11), z: 24),
        arm2: const _Arm(Pt(2, 11), z: 24),
      ),
      _lain(
        1,
        -70,
        head: 14,
        leg: const _Leg(Pt(36, 8), z: 10),
        arm: const _Arm(Pt(2, 11), z: 24),
        arm2: const _Arm(Pt(22, 11), z: 24),
      ),
    ]),
    tempo: (0.7, 0.15, 0.7, 0.15),
    tell: 0,
  ),
  'ab_scissors': _lift(
    _raiseHit,
    _swap(
      const _Leg.turned(24, 26, point: 30),
      const _Leg.turned(78, 80, point: 30),
      arm: const _Arm.turned(104, 96),
    ),
    tempo: (0.8, 0.1, 0.8, 0.1),
  ),
  'flutter_kicks': _lift(
    _raiseHit,
    _swap(
      const _Leg.turned(62, 64, point: 40),
      const _Leg.turned(82, 84, point: 40),
      arm: const _Arm.turned(104, 96),
    ),
    tempo: (0.35, 0.04, 0.35, 0.04),
  ),
  'russian_twist': _lift(_twistHit, _russian, tell: 0),
  'weighted_russian_twist': _lift(
    _twistHit,
    _russian,
    tell: 0,
    kit: [_heldPlate(13)],
  ),

  // ── Leg raises ──
  'leg_raise': _lift(
    _raiseHit,
    _film([
      _lain(0, -90, leg: const _Leg.turned(84, 84, point: 30), arm: _flatArms),
      _lain(1, -90, leg: const _Leg.turned(6, 6, point: 30), arm: _flatArms),
    ]),
    tell: 0.6,
  ),
  'lying_knee_raise': _lift(
    _raiseHit,
    _film([
      _lain(0, -90, leg: const _Leg.turned(80, 86, point: 20), arm: _flatArms),
      _lain(1, -90, leg: const _Leg.turned(-12, 92, point: 10), arm: _flatArms),
    ]),
  ),
  'hanging_knee_raise': _lift(
    {..._raiseHit, _forearms: 0.4},
    _dangle([
      (0, 2, 61, _hung(178, 186), null),
      (1, -12, 61, _hung(66, 182), null),
    ]),
    kit: [_rig(_barAt)],
  ),
  'hanging_leg_raise': _lift(
    {..._raiseHit, _forearms: 0.4},
    _dangle([
      (0, 2, 61, _hung(178, 184), null),
      (1, -16, 61, _hung(82, 84), null),
    ]),
    kit: [_rig(_barAt)],
  ),
  'toes_to_bar': _lift(
    {..._raiseHit, _forearms: 0.4, _lats: 0.4},
    _dangle([
      (0, 4, 61, _hung(182, 192), null),
      (0.5, -24, 61, _hung(74, 78), null),
      (1, -58, 60, _hung(-24, -28), null),
    ]),
    tell: 0.9,
    kit: [_rig(_barAt)],
  ),
  'captains_knee_raise': _lift(
    _raiseHit,
    _inChair(_hung(64, 180)),
    kit: [_chairBars],
  ),
  'captains_leg_raise': _lift(
    _raiseHit,
    _inChair(_hung(84, 86)),
    kit: [_chairBars],
  ),
  'dragon_flag': _lift(
    const {_abs: 1, _obliques: 0.5, _lats: 0.4, _glutes: 0.3},
    (p) {
      final a = lerp(-152, -99, p);
      const s = Pt(-50, 58);
      final hip = s - dir(a) * 50;
      return _pose(
        p,
        hip,
        a,
        head: -90 - a,
        leg: _Leg.turned(a + 181, a + 181, point: 40).from(hip),
        arm: const Arm(Pt(-82, 46), z: 15, upper: 25, fore: 24, side: 1),
      );
    },
    effort: Effort.back,
    kit: [_bench(from: -92, to: 30)],
  ),
  'hollow_rock': _lift(
    _raiseHit,
    _film([
      _lain(
        0,
        -56,
        hip: const Pt(4, 13),
        leg: const _Leg.turned(84, 85, point: 40),
        arm: const _Arm.turned(-44, -46),
      ),
      _lain(
        1,
        -84,
        hip: const Pt(-4, 14),
        leg: const _Leg.turned(58, 60, point: 40),
        arm: const _Arm.turned(-72, -74),
      ),
    ]),
    tempo: (0.7, 0.05, 0.7, 0.05),
  ),
  'l_sit': _lift(
    {..._raiseHit, _triceps: 0.6, _lats: 0.3},
    _film([
      const _Still(0, Pt(0, 34), 2, leg: _Leg(Pt(44, 8)), arm: _Arm(Pt(6, 21))),
      const _Still(
        1,
        Pt(0, 36),
        0,
        leg: _Leg.turned(86, 86, point: 30),
        arm: _Arm(Pt(6, 23)),
      ),
    ]),
    effort: Effort.hold,
    kit: [
      _SideKit(
        back: (g, _) => _lowBar(g, -17, g.colors.metal2),
        grip: (g, _) => _lowBar(g, 17, g.colors.metal),
        stands: const [Pt(-18, 0), Pt(30, 0)],
      ),
    ],
  ),

  // ── Planks ──
  'side_plank': _lift(
    const {_obliques: 1, _abs: 0.8, _glutes: 0.4, _sides: 0.3},
    _faces([
      for (final (t, roll, tilt) in const [(0.0, 82.0, 9.0), (1.0, 72.0, 0.0)])
        _Face(
          t,
          roll: roll,
          tilt: tilt,
          rise: t == 0 ? 24 : 10,
          shift: 72,
          right: const _Half(
            _Arm.turned(92, 40, upper: 28, fore: 16),
            Pt(10, 51.5),
            Pt(9, 8),
          ),
          left: const _Half(
            _Arm.turned(140, 216, upper: 28, fore: 24),
            Pt(10, 51.5),
            Pt(9, 8),
          ),
        ),
    ]),
    effort: Effort.hold,
  ),
  'reverse_plank': _lift(
    const {_abs: 0.8, _glutes: 1, _hams: 0.8, _triceps: 0.4, _lower: 0.6},
    _film([
      const _Still(
        0,
        Pt(2, 15),
        -34,
        leg: _Leg(Pt(80, 9), heel: -10),
        arm: _Arm(Pt(-46, 3), flat: true, side: 1),
      ),
      const _Still(
        1,
        Pt(0, 45),
        -62,
        head: 8,
        leg: _Leg(Pt(79, 9), heel: -16),
        arm: _Arm(Pt(-46, 3), flat: true, side: 1),
      ),
    ]),
    effort: Effort.hold,
  ),
  'plank_push_up': _lift(
    {..._holdHit, _triceps: 0.8, _chest: 0.5},
    _film([
      _still(0, _plankAt(35), arm: _onElbow),
      _Still(
        0.5,
        _plankAt(46).hip,
        _plankAt(46).lean,
        head: -8,
        leg: _still(0, _plankAt(46)).leg,
        arm: const _Arm(Pt(-2, 3), flat: true, fore: 26, z: 20),
        arm2: const _Arm(Pt(18, 5), upper: 30, fore: 30),
      ),
      _still(1, _plankAt(56.6), arm: _onHand),
    ]),
    tell: 0.5,
  ),
  'shoulder_taps': _lift(
    _holdHit,
    _film([
      _Still(
        0,
        _plankAt(56.6).hip,
        _plankAt(56.6).lean,
        head: -8,
        leg: _still(0, _plankAt(56.6)).leg,
        arm: _onHand,
        arm2: _onHand,
      ),
      _Still(
        1,
        _plankAt(56.6).hip,
        _plankAt(56.6).lean,
        head: -8,
        leg: _still(0, _plankAt(56.6)).leg,
        arm: const _Arm.turned(146, 20, upper: 25, fore: 24, z: 2),
        arm2: _onHand,
      ),
    ]),
  ),
  'spiderman': _lift(
    {..._holdHit, _obliques: 1, _chest: 0.5, _triceps: 0.4},
    _film([
      _still(0, _plankAt(56.6)),
      _Still(
        1,
        _plankAt(46).hip,
        _plankAt(46).lean,
        head: -8,
        leg: const _Leg.turned(92, 258, z: 24, upper: 38),
        leg2: _still(0, _plankAt(46)).leg,
        arm: const _Arm(Pt(-4.5, 3), flat: true, fore: 26, upper: 26, z: 20),
      ),
    ]),
  ),
  'mountain_climber': _lift(
    {..._holdHit, _quads: 0.6},
    _film([
      _Still(
        0,
        _plankAt(56.6).hip,
        _plankAt(56.6).lean,
        head: -8,
        leg: const _Leg.turned(110, 258),
        leg2: _still(0, _plankAt(56.6)).leg,
        arm: _onHand,
      ),
      _Still(
        1,
        _plankAt(56.6).hip,
        _plankAt(56.6).lean,
        head: -8,
        leg: _still(0, _plankAt(56.6)).leg,
        leg2: const _Leg.turned(110, 258),
        arm: _onHand,
      ),
    ]),
    tempo: (0.4, 0.06, 0.4, 0.06),
    tell: 0,
  ),
  'bear_crawl': _lift(
    {..._holdHit, _quads: 0.8, _sides: 0.4},
    _film([
      for (final (t, a) in const [(0.0, 1.0), (1.0, -1.0)])
        _Still(
          t,
          const Pt(0, 62),
          84,
          head: -12,
          leg: _Leg(Pt(-22 - 12 * a, 18), heel: 52, toe: 50),
          leg2: _Leg(Pt(-22 + 12 * a, 18), heel: 52, toe: 50),
          arm: _Arm(Pt(50 + 12 * a, 3), flat: true, side: 1, fore: 31),
          arm2: _Arm(Pt(50 - 12 * a, 3), flat: true, side: 1, fore: 31),
        ),
    ]),
    tempo: (0.7, 0.1, 0.7, 0.1),
    tell: 0,
  ),
  'bird_dog': _lift(
    const {_lower: 1, _glutes: 1, _abs: 0.8, _front: 0.3},
    _film([
      const _Still(0, _four, _fourLean, head: -10, leg: _kneel, arm: _palm),
      const _Still(
        1,
        _four,
        _fourLean,
        head: -6,
        leg: _kneel,
        leg2: _Leg.turned(274, 272, point: 20),
        arm: _Arm.turned(84, 84),
        arm2: _palm,
      ),
    ]),
  ),
  'dead_bug': _lift(
    _holdHit,
    _film([
      _lain(
        0,
        -90,
        leg: const _Leg.turned(2, 92),
        arm: const _Arm.turned(0, 0),
      ),
      _lain(
        1,
        -90,
        leg: const _Leg.turned(2, 92),
        leg2: const _Leg.turned(82, 84, point: 20),
        arm: const _Arm.turned(-78, -80),
        arm2: const _Arm.turned(0, 0),
      ),
    ]),
  ),
  'superman': _lift(
    const {_lower: 1, _glutes: 0.8, _hams: 0.4, _rear: 0.4},
    _film([
      const _Still(
        0,
        _flatHip,
        90,
        leg: _Leg.turned(268, 268, point: 50),
        arm: _Arm.turned(92, 92),
      ),
      const _Still(
        1,
        _flatHip,
        70,
        head: -14,
        leg: _Leg.turned(286, 290, point: 50),
        arm: _Arm.turned(68, 64),
      ),
    ]),
  ),
  'downward_dog': _lift(
    const {_hams: 0.8, _calves: 0.8, _front: 0.8, _lats: 0.5, _abs: 0.4},
    _film([
      const _Still(
        0,
        Pt(45, 41),
        67,
        head: -8,
        leg: _Leg(Pt(-34, 9), heel: 64, toe: 62),
        arm: _Arm(Pt(80, 3), flat: true),
      ),
      const _Still(
        1,
        Pt(4, 86),
        138,
        leg: _Leg(Pt(-34, 9), heel: 10, toe: 10),
        arm: _Arm(Pt(80, 3), flat: true),
      ),
    ]),
    effort: Effort.hold,
  ),
  'suspension_jackknife': _lift(
    {..._holdHit, _quads: 0.3},
    _film([
      _still(0, _pushUp(feet: 26)(0)),
      _Still(
        1,
        const Pt(-44, 68),
        100,
        head: -12,
        leg: const _Leg(Pt(-70, 36), heel: 60),
        arm: const _Arm(Pt(-4.5, 3), flat: true, fore: 26, z: 22),
      ),
    ]),
    kit: [_straps(const Pt(-104, 200), feet: true)],
  ),
  'ab_wheel': _lift(
    const {_abs: 1, _lats: 0.6, _obliques: 0.5, _triceps: 0.3},
    _film([
      _kneelTall(0, 4, const _Arm(Pt(52, 10), z: 9), lean: 68, head: -6),
      _kneelTall(1, 52, const _Arm(Pt(136, 10), z: 9), lean: 80, head: -8),
    ]),
    tell: 0.7,
    kit: [
      _SideKit(
        midFar: (g, q) => g.plate(q.load, 9.5),
        held: (q) => _round(q.load, 9),
      ),
    ],
  ),

  // ── Turning and bending ──
  'side_bend': _lift(
    _twistHit,
    _faces([
      _Face.stand(
        0,
        const _Arm.turned(178, 178),
        arm2: const _Arm.turned(60, -60, upper: 26, fore: 24),
        tilt: 6,
      ),
      _Face.stand(
        1,
        const _Arm.turned(178, 178),
        arm2: const _Arm.turned(60, -60, upper: 26, fore: 24),
        tilt: -22,
      ),
    ]),
  ),
  'dumbbell_side_bend': _lift(
    _twistHit,
    _faces([
      _Face.stand(0, const _Arm.turned(176, 178), arm2: _akimbo, tilt: 6),
      _Face.stand(1, const _Arm.turned(178, 180), arm2: _akimbo, tilt: -20),
    ]),
    kit: [_pair(one: true)],
  ),
  'pallof_press': _lift(
    _holdHit,
    _faces([
      _Face.stand(0, const _Arm(Pt(3, 132), side: -1, upper: 22, fore: 26)),
      _Face.stand(1, const _Arm(Pt(3, 140), side: -1, upper: 11, fore: 15)),
    ]),
    kit: [_towers(138, one: true)],
  ),
  'cable_twist_down': _lift(
    _twistHit,
    _twist(const Pt(50, 172), const Pt(-38, 92)),
    kit: [_towers(186, one: true)],
  ),
  'cable_twist_up': _lift(
    _twistHit,
    _twist(const Pt(44, 92), const Pt(-44, 168)),
    kit: [_towers(18, one: true)],
  ),
  'landmine_twist': _lift(
    _twistHit,
    _faces([
      _Face.stand(
        0,
        const _Arm(Pt(38, 102), fore: 27),
        arm2: const _Arm(Pt(-34, 108), side: 1, upper: 24, fore: 28),
      ),
      _Face.stand(
        0.5,
        const _Arm(Pt(5, 158), upper: 24, fore: 26),
        arm2: const _Arm(Pt(5, 158), upper: 24, fore: 26),
      ),
      _Face.stand(
        1,
        const _Arm(Pt(-34, 108), side: 1, upper: 24, fore: 28),
        arm2: const _Arm(Pt(38, 102), fore: 27),
      ),
    ]),
    tell: 0.8,
    kit: [
      _FaceKit(
        front: (g, q) {
          const pivot = Pt(0, 6);
          final h = (q.hand(1) + q.hand(-1)) * 0.5, d = (h - pivot).unit;
          g.pen(bar(pivot, h + d * 10, 3.2), g.colors.metal);
          g.pen(box(-9, 0, 18, 8), g.colors.gear2);
          g.pen(
            bar(h - d * 24 + d.front * 15, h - d * 24 - d.front * 15, 5),
            g.colors.gear,
          );
        },
        held: (q) => _round((q.hand(1) + q.hand(-1)) * 0.5, 12),
      ),
    ],
  ),
  'torso_rotation': _lift(
    _twistHit,
    _faces([
      for (final (t, x) in const [(0.0, -16.0), (1.0, 16.0)])
        _Face(
          t,
          hipY: 57,
          tilt: x * 0.25,
          right: _Half(
            const _Arm.turned(112, -28, upper: 26, fore: 26),
            Pt(13 + x, 47),
            Pt(13 + x * 1.3, 12),
          ),
          left: _Half(
            const _Arm.turned(112, -28, upper: 26, fore: 26),
            Pt(13 - x, 47),
            Pt(13 - x * 1.3, 12),
          ),
        ),
    ]),
    kit: [
      _stool(high: 74),
      _FaceKit(
        back: (g, q) {
          for (final s in const [1.0, -1.0]) {
            g.pen(box(s * 42 - 2.4, 0, 4.8, 148), g.colors.frame);
            g.pen(bar(Pt(s * 42, 146), q.hand(s), 3.4), g.colors.metal);
          }
          g.pen(box(-50, 0, 100, 4), g.colors.frame);
        },
        stands: const [Pt(-50, 0), Pt(50, 150)],
      ),
    ],
  ),

  // ── The neck ──
  // shortcut: the body map has no muscle for the front of the neck, so these
  // count for the traps; add one when people ask for it.
  'neck_curl': _lift(const {_traps: 1}, _neck(1), kit: [_bench()]),
  'weighted_neck_curl': _lift(
    const {_traps: 1},
    _neck(1, held: true),
    kit: [_bench(), _onHead(1)],
  ),
  'neck_extension': _lift(
    const {_traps: 1},
    _neck(-1),
    kit: [_bench(from: -62, to: 44)],
  ),
  'weighted_neck_extension': _lift(
    const {_traps: 1},
    _neck(-1, held: true),
    kit: [_bench(from: -62, to: 44), _onHead(-1)],
  ),

  // ── The whole body ──
  'ball_slam': _lift(
    const {
      _abs: 1,
      _lats: 1,
      _front: 0.6,
      _glutes: 0.5,
      _quads: 0.5,
      _triceps: 0.4,
    },
    _film([
      _Still(
        0,
        _onToes(11, 22) + const Pt(0, 87),
        -6,
        leg: _Leg(_onToes(11, 22), heel: 22, toe: 22),
        arm: const _Arm.turned(-4, -12, z: 9),
      ),
      _Still(
        1,
        _stand(22, 84),
        60,
        head: -16,
        arm: const _Arm(Pt(38, 36), z: 9),
      ),
    ]),
    tempo: (0.5, 0.25, 1.1, 0.25),
    tell: 0,
    kit: [_ball()],
  ),
  'battle_ropes': _lift(
    const {
      _front: 1,
      _sides: 0.8,
      _forearms: 1,
      _abs: 0.6,
      _biceps: 0.5,
      _quads: 0.3,
    },
    _film([
      _Still(
        0,
        _stand(12, 48),
        26,
        head: -14,
        arm: const _Arm(Pt(48, 128)),
        arm2: const _Arm(Pt(42, 88)),
      ),
      _Still(
        1,
        _stand(12, 48),
        26,
        head: -14,
        arm: const _Arm(Pt(42, 88)),
        arm2: const _Arm(Pt(48, 128)),
      ),
    ]),
    tempo: (0.25, 0.02, 0.25, 0.02),
    tell: 0,
    kit: [
      _SideKit(
        back: (g, q) {
          g.pen(box(162, 0, 5, 24), g.colors.frame);
          _rope(g, q.hand(true), q.angle * 2 - 1, g.colors.gear3);
        },
        grip: (g, q) =>
            _rope(g, q.hand(false), 1 - q.angle * 2, g.colors.gear2),
        stands: const [Pt(168, 0)],
      ),
    ],
  ),
  'jumping_jack': _lift(
    const {_calves: 1, _sides: 0.8, _quads: 0.6, _glutes: 0.6},
    _faces([
      const _Face(
        0,
        right: _Half(_Arm.turned(172, 174), Pt(10, 51.5), Pt(9, 8)),
      ),
      const _Face(
        1,
        hipY: 92,
        right: _Half(_Arm.turned(32, 8), Pt(22, 49), Pt(33, 8)),
      ),
    ]),
    tempo: (0.45, 0.08, 0.45, 0.08),
  ),
  'jump_rope': _lift(
    const {_calves: 1, _quads: 0.5, _forearms: 0.5, _sides: 0.3},
    _faces([
      for (final (t, up) in const [(0.0, 9.0), (1.0, 0.0)])
        _Face(
          t,
          rise: up,
          right: const _Half(
            _Arm.turned(168, 112, fore: 28),
            Pt(9, 51.5),
            Pt(8, 8),
          ),
        ),
    ]),
    tempo: (0.24, 0.02, 0.24, 0.02),
    tell: 0,
    kit: [
      _FaceKit(
        back: (g, q) {
          if (q.angle > 0.5) _skip(g, q);
        },
        front: (g, q) {
          if (q.angle <= 0.5) _skip(g, q);
        },
        held: (_) => const [Pt(-62, 0), Pt(62, 0)],
        stands: const [Pt(0, 216)],
      ),
    ],
  ),
  'high_knees': _lift(
    _runHit,
    _marching(),
    tempo: (0.35, 0.05, 0.35, 0.05),
    tell: 0,
  ),
  'high_knee_skips': _lift(
    _runHit,
    _marching(hop: 11),
    tempo: (0.5, 0.05, 0.5, 0.05),
    tell: 0,
  ),

  // ── For the heart ──
  'running': _lift(_runHit, _run(), tempo: _stride, tell: 0),
  'treadmill': _lift(_runHit, _run(), tempo: _stride, tell: 0, kit: [_belt]),
  'sprint': _lift(
    _runHit,
    _run(lean: 18, ahead: 24, behind: 50, kick: 44, swing: 60, knee: 34),
    tempo: (0.22, 0.01, 0.22, 0.01),
    tell: 0,
  ),
  'walking': _lift(
    const {_calves: 1, _quads: 0.8, _glutes: 0.8, _hams: 0.6},
    _run(lean: 2, ahead: 28, behind: 28, kick: 6, swing: 24, knee: 4, bent: 24),
    tempo: (0.6, 0.03, 0.6, 0.03),
    tell: 0,
  ),
  'cycling': _lift(_rideHit, _ride(), tempo: _spin, tell: 0.2, kit: [_bike()]),
  'spinning': _lift(
    _rideHit,
    _ride(hip: const Pt(-14, 108), lean: 46, hands: const Pt(60, 112)),
    tempo: (0.3, 0.01, 0.3, 0.01),
    tell: 0.2,
    kit: [_bike(r: 24, top: 106)],
  ),
  'air_bike': _lift(
    {..._rideHit, _front: 0.6, _lats: 0.6, _triceps: 0.4},
    _ride(lean: 14, hands: const Pt(38, 126), pull: 24),
    tempo: _spin,
    tell: 0.2,
    kit: [_bike(wheel: const Pt(64, 36), r: 30, fan: true, poles: true)],
  ),
  'recumbent_bike': _lift(
    _rideHit,
    _ride(
      hip: const Pt(-34, 52),
      lean: -18,
      crank: const Pt(38, 46),
      hands: const Pt(-16, 54),
      heel: -40,
    ),
    tempo: _spin,
    tell: 0.2,
    kit: [
      _bike(
        crank: const Pt(38, 46),
        wheel: const Pt(70, 30),
        top: 96,
        saddle: false,
        poles: false,
      ),
      _seat(high: 60),
    ],
  ),
  'elliptical': _lift(
    {..._rideHit, _front: 0.4, _lats: 0.4},
    (p) {
      Leg leg(bool far) {
        final at = _pedal(const Pt(0, 30), 20, p, far, 0.45);
        return Leg(at + const Pt(-6, 9), heel: 8);
      }

      final d = Pt(lerp(-16, 16, p), 0);
      return _pose(
        p,
        const Pt(0, 111),
        6,
        leg: leg(false),
        leg2: leg(true),
        arm: Arm(const Pt(40, 132) + d),
        arm2: Arm(const Pt(40, 132) - d),
      );
    },
    tempo: (0.6, 0.03, 0.6, 0.03),
    tell: 0.2,
    kit: [_glider],
  ),
  'rowing_machine': _lift(
    _rowErgHit,
    _film([
      _Still(
        0,
        const Pt(24, 31),
        22,
        head: -12,
        leg: const _Leg(Pt(66, 26), heel: 16),
        arm: const _Arm(Pt(88, 62), z: 10),
      ),
      _Still(
        0.55,
        const Pt(-16, 31),
        8,
        leg: const _Leg(Pt(66, 26), heel: -30),
        arm: const _Arm(Pt(50, 62), z: 10),
      ),
      _Still(
        1,
        const Pt(-20, 31),
        -20,
        leg: const _Leg(Pt(66, 26), heel: -30),
        arm: const _Arm(Pt(-6, 64), z: 10, upper: 28, fore: 31),
      ),
    ]),
    tempo: (0.9, 0.15, 1.5, 0.15),
    kit: [_rower],
  ),
  'ski_erg': _lift(
    const {
      _lats: 1,
      _abs: 1,
      _triceps: 0.8,
      _glutes: 0.4,
      _lower: 0.4,
      _hams: 0.3,
    },
    _film([
      _Still(0, _stand(2, 4), 2, arm: const _Arm.turned(44, 18, z: 12)),
      _Still(
        0.6,
        _stand(10, 30),
        34,
        head: -10,
        arm: const _Arm(Pt(36, 92), z: 14, upper: 28, fore: 30),
      ),
      _Still(
        1,
        _stand(14, 42),
        50,
        head: -14,
        arm: const _Arm.turned(206, 204, z: 16),
      ),
    ]),
    tempo: (0.8, 0.1, 1.1, 0.1),
    tell: 0.45,
    kit: [_skier],
  ),
  'stair_machine': _lift(
    const {_glutes: 1, _quads: 1, _calves: 0.6, _hams: 0.5},
    (p) {
      final a = lerp(8, 34, p), b = lerp(34, 8, p);
      return _pose(
        p,
        const Pt(-6, 118),
        12,
        head: -4,
        leg: Leg(Pt(lerp(-4, 12, p), a + 24)),
        leg2: Leg(Pt(lerp(12, -4, p), b + 24)),
        arm: const Arm(Pt(38, 124)),
      );
    },
    tempo: (0.7, 0.05, 0.7, 0.05),
    tell: 0,
    kit: [_stairs],
  ),
};

const _stride = (0.34, 0.02, 0.34, 0.02), _spin = (0.45, 0.01, 0.45, 0.01);

// ── Parts that only these need ──

/// Both hands go together from [from] to [to], across the body.
FrontPose Function(double) _twist(Pt from, Pt to) {
  _Arm own(Pt at) => _Arm(at, side: at.x > 0 ? -1 : 1, upper: 28, fore: 32);
  return _faces([
    for (final (t, at) in [(0.0, from), (1.0, to)])
      _Face.stand(t, own(at), arm2: own(Pt(-at.x, at.y + 1))),
  ]);
}

/// Lying on a bench with the head off its end: on the back with [side] 1.
SidePose Function(double) _neck(double side, {bool held = false}) => _film([
  for (final (t, a) in [(0.0, -22.0), (1.0, 26.0)])
    _Still(
      t,
      const Pt(0, 57),
      -90 * side,
      head: a * side,
      leg: side > 0
          ? const _Leg(Pt(36, 8), z: 14)
          : const _Leg.turned(262, 236, point: 40),
      arm: held
          ? _Arm(
              const Pt(0, 57) + dir(-90 * side) * 50 + _brow(side, a * side),
              upper: 25,
              fore: 25,
              z: 12,
              side: side > 0 ? 1 : -1,
            )
          : side > 0
          ? const _Arm.turned(86, 70, z: 14)
          : const _Arm.turned(196, 180),
    ),
]);

/// From the shoulder to the forehead, or to the back of the head.
Pt _brow(double side, double head) {
  final u = dir(-90 * side + head);
  return u * 23 + Pt(u.y, -u.x) * (13 * side);
}

_SideKit _onHead(double side) => _Kit(
  midFar: (g, q) => g.plate(q.shoulder + _brow(side, q.head), 11),
  held: (q) => _round(q.shoulder + _brow(side, q.head), 11),
);

void _lowBar(Gear g, double z, Color color) {
  final a = deep(const Pt(-10, 22), z), b = deep(const Pt(22, 22), z);
  for (final p in [a, b]) {
    g.pen(bar(p, Pt(p.x, 2), 3.4), g.colors.frame);
    g.pen(box(p.x - 6, 0, 12, 3), g.colors.frame);
  }
  g.pen(bar(a, b, 3.4), color);
}

/// A heavy rope from a hand to the floor, with a wave in it.
void _rope(Gear g, Pt from, double way, Color color) {
  Pt at(double t) =>
      Pt(lerp(from.x, 164, t), lerp(from.y, 12, sqrt(t))) +
      Pt(0, sin(t * pi * 3) * 13 * way * (1 - t));
  for (var i = 0; i < 20; i++) {
    g.pen(bar(at(i / 20), at((i + 1) / 20), 4), color);
  }
}

/// The skipping rope, below the feet or over the head.
void _skip(Gear g, FrontPose q) {
  final h = q.hand(1), to = lerp(-4, 212, ease(q.angle));
  Pt at(double t) {
    final a = t * pi;
    return Pt(cos(a) * (h.x + 12 * sin(a)), lerp(h.y, to, sin(a)));
  }

  for (var i = 0; i < 24; i++) {
    g.pen(bar(at(i / 24), at((i + 1) / 24), 2), g.colors.metal);
  }
}

final _glider = _SideKit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(box(-60, 0, 126, 4.4, 2.2), c.frame);
    pen(disc(const Pt(-52, 30), 18), c.gear);
    pen(disc(const Pt(-52, 30), 13), c.gear2);
    pen(bar(const Pt(50, 3), const Pt(54, 150), 5), c.frame);
    pen(box(47, 148, 12, 18, 3), c.gear);
    final f = _pedal(const Pt(0, 30), 20, q.angle, true, 0.45);
    pen(bar(const Pt(-52, 30), f + const Pt(10, -2), 4), c.metal2);
    pen(bar(const Pt(54, 84), q.hand(true), 3.4), c.metal2);
    pen(bar(const Pt(54, 84), f + const Pt(10, -2), 3.4), c.metal2);
  },
  grip: (g, q) {
    final pen = g.pen, c = g.colors;
    final f = _pedal(const Pt(0, 30), 20, q.angle, false, 0.45);
    pen(bar(const Pt(-52, 26), f + const Pt(10, -2), 4.4), c.metal);
    pen(bar(f + const Pt(-14, 0), f + const Pt(16, 0), 4), c.gear);
    pen(bar(const Pt(52, 82), f + const Pt(14, -2), 3.4), c.metal);
    pen(bar(const Pt(52, 82), q.hand(false) + const Pt(0, 5), 3.4), c.metal);
  },
  stands: const [Pt(-72, 0), Pt(68, 168)],
);

final _rower = _SideKit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(bar(const Pt(-60, 11), const Pt(92, 17), 5), c.frame);
    pen(bar(const Pt(-56, 11), const Pt(-56, 2), 5), c.frame);
    pen(box(-64, 0, 18, 3.6), c.frame);
    pen(box(82, 0, 36, 3.6), c.frame);
    pen(disc(const Pt(102, 30), 25), c.gear);
    pen(disc(const Pt(102, 30), 20), c.gear2);
    pen(disc(const Pt(102, 30), 5), c.metal);
    pen(bar(const Pt(98, 54), const Pt(90, 84), 3.4), c.frame);
    pen(bar(const Pt(92, 46), q.load, 1.4), c.metal);
    pen(bar(const Pt(66, 12), const Pt(82, 40), 5), c.pad2);
  },
  midFar: (g, q) =>
      g.pen(bar(deep(q.load, -24), deep(q.load, 20), 3), g.colors.metal),
  mid: (g, q) => g.pen(box(q.hip.x - 15, q.hip.y - 18, 28, 6, 3), g.colors.pad),
  grip: (g, q) =>
      g.pen(bar(deep(q.load, 0), deep(q.load, 22), 3), g.colors.metal),
  held: (_) => _round(const Pt(102, 30), 25),
  stands: const [Pt(-66, 0), Pt(128, 86)],
);

final _skier = _SideKit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(box(66, 0, 6, 214), c.frame);
    pen(box(40, 0, 42, 4.4, 2.2), c.frame);
    pen(disc(const Pt(69, 190), 21), c.gear);
    pen(disc(const Pt(69, 190), 16), c.gear2);
    pen(disc(const Pt(69, 190), 4), c.metal);
    pen(bar(const Pt(52, 206), q.hand(true), 1.4), c.metal2);
  },
  grip: (g, q) =>
      g.pen(bar(const Pt(50, 204), q.hand(false), 1.4), g.colors.metal),
  stands: const [Pt(40, 0), Pt(92, 214)],
);

final _stairs = _SideKit(
  back: (g, q) {
    final pen = g.pen, c = g.colors;
    pen(
      poly(const [Pt(-40, 0), Pt(62, 0), Pt(62, 60), Pt(30, 44), Pt(-40, 12)]),
      c.gear,
    );
    pen(bar(const Pt(56, 30), const Pt(50, 150), 5), c.frame);
    pen(bar(const Pt(52, 126), const Pt(8, 116), 3.6), c.metal2);
    pen(box(44, 148, 12, 20, 3), c.gear2);
    _tread(g, q.legs.$2.ankle, -17);
  },
  mid: (g, q) => _tread(g, q.legs.$1.ankle, 9),
  stands: const [Pt(-42, 0), Pt(66, 170)],
);
void _tread(Gear g, Pt ankle, double z) {
  final a = deep(ankle, z) + const Pt(6, -10.5);
  g.pen(box(a.x - 18, a.y - 2, 38, 5, 2), g.colors.gear2);
}
