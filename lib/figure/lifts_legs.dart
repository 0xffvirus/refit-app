part of 'lifts.dart';

const _squatHit = {_quads: 1.0, _glutes: 1.0, _hams: 0.4, _lower: 0.4};
const _frontSquatHit = {_quads: 1.0, _glutes: 0.8, _abs: 0.4, _lower: 0.3};
const _wideHit = {_glutes: 1.0, _quads: 1.0, _hams: 0.5};
const _lungeHit = {_quads: 1.0, _glutes: 1.0, _hams: 0.4};
const _hingeHit = {_hams: 1.0, _glutes: 1.0, _lower: 0.5};
const _pullHit = {
  _glutes: 1.0,
  _hams: 1.0,
  _lower: 1.0,
  _quads: 0.4,
  _traps: 0.4,
};
const _bridgeHit = {_glutes: 1.0, _hams: 0.5, _quads: 0.3};
const _calfHit = {_calves: 1.0};

/// Straight arms down from [s].
Arm _down(Pt s, [double? z]) => Arm(s + const Pt(1, -62.4), z: z ?? 23);

/// A squat with what is held [up] the back and [ahead] of it kept over the
/// middle of the foot.
SidePose Function(double) _squat({
  double up = 46,
  double ahead = 4,
  double deep = 1,
  double feet = 9,
  required Arm Function(Pt shoulder, Pt load, double p) arm,
}) => (p) {
  final d = p * deep;
  final hip = _stand(lerp(7, 34, pow(d, 0.8).toDouble()), lerp(-3, 99, d));
  final r = sqrt(up * up + ahead * ahead);
  // Nobody leans back to hold a weight in front, however light they are.
  final lean = max(
    -3.0,
    asin(((_mid - hip.x) / r).clamp(-1, 1)) / rad - atan2(ahead, up) / rad,
  );
  final u = dir(lean);
  final load = hip + u * up + Pt(u.y, -u.x) * ahead;
  return _pose(
    p,
    hip,
    lean,
    head: lerp(-4, -22, d),
    leg: Leg(_foot, z: feet),
    arm: arm(_shoulder(hip, lean), load, p),
    load: load,
  );
};

Arm _onBack(Pt s, Pt load, double p) =>
    Arm(load, upper: 25, fore: 27, side: 1, z: 20);
final _backSquat = _squat(up: 53.5, ahead: -8.5, arm: _onBack);
final _frontSquat = _squat(
  up: 48,
  ahead: 13,
  arm: (s, load, p) => Arm(load, elbow: s + dir(lerp(104, 96, p)) * 28, z: 20),
);
final _airSquat = _squat(
  up: 44,
  ahead: 6,
  arm: (s, _, p) => Arm(s + dir(lerp(150, 86, clamp01(p * 2))) * 61),
);
final _hungSquat = _squat(up: 44, ahead: 1, arm: (s, _, _) => _down(s));
final _cupSquat = _squat(
  up: 36,
  ahead: 21,
  arm: (s, load, _) => Arm(load, z: 7, upper: 27, fore: 28),
);

/// Bending at the hips with soft knees.
SidePose Function(double) _hinge({
  double bend = 72,
  double knees = 37,
  Arm Function(Pt shoulder, Pt hip, double lean, double p)? arm,
  Pt? Function(Pt shoulder, Pt hip, double lean)? load,
}) => (p) {
  final hip = _stand(lerp(-1, -3, p), lerp(2, knees, p));
  final lean = lerp(1, bend, p), s = _shoulder(hip, lean);
  return _pose(
    p,
    hip,
    lean,
    head: lerp(0, -18, p),
    arm: arm?.call(s, hip, lean, p) ?? Arm(_hang(s, _mid + 1), z: 20),
    load: load?.call(s, hip, lean),
  );
};

Pt _backBar(Pt hip, double lean) {
  final u = dir(lean);
  return hip + u * 53.5 - Pt(u.y, -u.x) * 8.5;
}

/// From the floor to standing, as in a deadlift.
SidePose Function(double) _raise({
  double from = 0,
  double x = _mid + 1,
  double upright = 0,
  double feet = 9,
  double z = 20,
}) => (q) {
  final p = lerp(from, 1, q);
  final lean = keys(p, [(0, 65 - upright), (0.45, 55 - upright), (1, 1)]);
  final hip = _stand(
    keys(p, [(0, 12 + upright * 0.3), (0.45, 1), (1, -1)]),
    keys(p, [(0, 70 + upright * 0.5), (0.45, 42), (1, 2)]),
  );
  return _pose(
    q,
    hip,
    lean,
    head: lerp(-30, 0, p),
    leg: Leg(_foot, z: feet),
    arm: Arm(_hang(_shoulder(hip, lean), x), z: z),
  );
};

/// A step to the front or to the back, or down between feet that stay.
SidePose Function(double) _step({
  double from = 0,
  bool back = false,
  Arm Function(Pt shoulder, double p)? arm,
  Pt? Function(Pt hip)? load,
  double lean = 4,
}) => (q) {
  final p = lerp(from, 1, q);
  final off = back ? lerp(0, -84, 1) : 0.0;
  final hip = back
      ? Pt(
          keys(p, [(0, 1), (0.55, -24), (1, -40.5)]),
          keys(p, [(0, 94.6), (0.55, 78), (1, 54)]),
        )
      : Pt(
          keys(p, [(0, 1), (0.55, 33), (1, 43.5)]),
          keys(p, [(0, 94.6), (0.55, 78), (1, 54)]),
        );
  final u = clamp01(p / 0.55);
  final heel = lerp(0, 60, clamp01((p - 0.12) / 0.88));
  final s = _shoulder(hip, lean);
  final hinder = Leg(
    _onToes(back ? lerp(11, 11 + off, ease(u)) : 11, heel) +
        Pt(0, back ? 8 * sin(pi * u) : 0),
    heel: heel,
    toe: heel,
    z: -8,
  );
  return _pose(
    q,
    hip,
    lean,
    leg: back
        ? const Leg(_foot, z: 8)
        : Leg(
            Pt(84 * ease(u), _ankle + 12 * sin(pi * u)),
            heel: -14 * sin(pi * u),
            z: 8,
          ),
    leg2: hinder,
    arm: arm?.call(s, p) ?? _down(s),
    load: load?.call(hip),
  );
};

Arm _hips(Pt s, double p) =>
    Arm(s + const Pt(6, -46), upper: 24, fore: 26, z: 20);

/// The back foot is up on a bench.
SidePose Function(double) _raisedFoot(
  Arm Function(Pt s, double p) arm, {
  Pt? Function(Pt hip)? load,
}) => (p) {
  final hip = Pt(lerp(-12, -36, p), lerp(86, 54, p));
  final s = _shoulder(hip, 8);
  return _pose(
    p,
    hip,
    8,
    leg: const Leg(Pt(4, 8), z: 8),
    leg2: Leg(Pt(lerp(-76, -80, p), 50), heel: 150, z: -8),
    arm: arm(s, p),
    load: load?.call(hip),
  );
};

/// Lying with the shoulders on a bench and the hips up and down.
SidePose Function(double) _thrust({
  bool one = false,
  double from = 0,
  bool floor = false,
  bool hold = true,
}) => (q) {
  final p = lerp(from, 1, q);
  final s = floor ? const Pt(-50, 13) : const Pt(-48, 48);
  final lean = floor ? lerp(-90, -126, p) : lerp(-52, -88, p);
  final hip = s - dir(lean) * 50;
  final crease = hip + Pt(dir(lean).y, -dir(lean).x) * 12 + const Pt(4, 2);
  return _pose(
    q,
    hip,
    lean,
    head: floor ? lerp(0, 34, p) : lerp(-4, 26, p),
    leg: Leg(Pt(floor ? 34 : 42, 8), z: 11),
    leg2: one
        ? Leg(
            hip + dir(lerp(70, floor ? 56 : 84, p)) * 85,
            heel: lerp(-110, floor ? -124 : -96, p),
          )
        : null,
    arm: hold
        ? Arm(crease, z: 24, upper: 26, fore: 28, side: -1)
        : floor
        ? const Arm(Pt(8, 4), flat: true, z: 22, upper: 29, fore: 29)
        : Arm(s + const Pt(26, -2), z: 24, upper: 24, fore: 24, side: -1),
    load: crease,
  );
};

/// Up on the toes, on a step.
SidePose Function(double) _toes({
  Arm Function(Pt shoulder, double p)? arm,
  bool one = false,
  Pt Function(Pt hip)? load,
  double high = 12,
}) => (p) {
  final a = lerp(high > 0 ? -17 : 0, 36, p);
  final foot = _onToes(11, a) + Pt(0, high);
  final hip = foot + dir(lerp(9, 3, p)) * 43 + dir(lerp(0, 2, p)) * 44;
  final s = _shoulder(hip, 1);
  return _pose(
    p,
    hip,
    1,
    leg: Leg(foot, heel: a, toe: a, z: 9),
    leg2: one
        ? Leg(hip + dir(172) * 44 + dir(252) * 43, heel: 90, z: -9)
        : null,
    arm: arm?.call(s, p) ?? _down(s, 21),
    load: load?.call(hip),
  );
};

/// On hands and knees.
const _four = Pt(0, 52), _fourLean = 80.0;
const _kneel = _Leg.turned(180, 270, point: 84);
const _palm = _Arm(Pt(47, 3), flat: true, side: 1, upper: 29, fore: 29);

SidePose Function(double) _onSled({
  double tilt = -24,
  double back = -24,
  required Pt foot,
}) => (p) {
  final hip = foot + dir(tilt) * lerp(85, 46, p) + Pt(lerp(0, -8, p), 0);
  final s = _shoulder(hip, back);
  return _pose(
    p,
    hip,
    back,
    leg: Leg(foot, heel: tilt * 0.9, z: 10),
    arm: Arm(s + dir(back + 60) * 14, upper: 26, fore: 28, z: 22),
    load: s,
  );
};

/// Two wheels under what is pushed.
_SideKit _sled(double Function(SidePose q) x) => _Kit(
  back: (g, q) {
    final pen = g.pen, c = g.colors, at = x(q);
    pen(box(at - 4, 3, 66, 5), c.frame);
    for (final off in const [2.0, 50.0]) {
      pen(box(at + off, 6, 4.4, 84), c.metal2);
    }
    for (var i = 0; i < 3; i++) {
      pen(box(at + 14, 9 + i * 6.5, 32, 5.6, 2), i.isEven ? c.gear : c.gear2);
    }
  },
  held: (q) => [Pt(x(q) - 4, 0), Pt(x(q) + 60, 92)],
);

final _legLifts = <String, Lift>{
  // ── Squats ──
  'front_squat': _lift(
    _frontSquatHit,
    _frontSquat,
    effort: Effort.back,
    kit: [_bar()],
  ),
  'goblet_squat': _lift(
    _frontSquatHit,
    _cupSquat,
    effort: Effort.back,
    kit: [_oneBell()],
  ),
  'kettlebell_goblet_squat': _lift(
    _frontSquatHit,
    _cupSquat,
    effort: Effort.back,
    kit: [_kettle(way: 180)],
  ),
  'bodyweight_squat': _lift(_squatHit, _airSquat, effort: Effort.back),
  'dumbbell_squat': _lift(
    _squatHit,
    _hungSquat,
    effort: Effort.back,
    kit: [_bells()],
  ),
  'smith_squat': _lift(
    _squatHit,
    _backSquat,
    effort: Effort.back,
    kit: [_smith(_mid)],
  ),
  'pause_squat': _lift(
    _squatHit,
    _backSquat,
    effort: Effort.back,
    tempo: (1.9, 2.4, 1.2, 0.5),
    kit: [_bar()],
  ),
  'box_squat': _lift(
    _squatHit,
    _squat(up: 53.5, ahead: -8.5, deep: 0.82, arm: _onBack),
    effort: Effort.back,
    kit: [_block(-52, 36, 33), _bar()],
  ),
  'band_squat': _lift(
    _squatHit,
    _squat(
      up: 46,
      ahead: 4,
      arm: (s, _, _) => Arm(s + const Pt(7, -2), upper: 25, fore: 26, z: 20),
    ),
    effort: Effort.back,
    kit: [_band(const Pt(8, 2))],
  ),
  'suspension_squat': _lift(
    _squatHit,
    _squat(
      up: 46,
      ahead: -12,
      arm: (s, _, p) => Arm(Pt(lerp(58, 62, p), lerp(132, 112, p)), side: -1),
    ),
    effort: Effort.back,
    kit: [_straps(const Pt(92, 220))],
  ),
  'overhead_squat': _lift(
    {..._squatHit, _front: 0.6, _sides: 0.6, _traps: 0.5},
    _squat(
      up: 108,
      ahead: -3,
      arm: (s, load, _) => Arm(load, z: 30, upper: 29, fore: 31),
    ),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'zercher_squat': _lift(
    {..._frontSquatHit, _biceps: 0.4},
    _squat(
      up: 27,
      ahead: 17,
      arm: (s, load, _) =>
          Arm(load + const Pt(4, 27), elbow: load + const Pt(1, -3), z: 14),
    ),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'belt_squat': _lift(
    _squatHit,
    _squat(up: 46, ahead: 2, arm: (s, _, p) => Arm(Pt(44, lerp(112, 92, p)))),
    effort: Effort.back,
    kit: [
      _SideKit(
        back: (g, q) {
          final c = g.colors;
          g.pen(box(-46, 0, 104, 4), c.frame);
          g.pen(box(46, 0, 4.4, 116), c.frame);
          g.pen(bar(const Pt(36, 114), const Pt(50, 114), 4), c.frame);
        },
        mid: (g, q) {
          final c = g.colors, low = q.hip + const Pt(6, -12);
          g.pen(bar(low, Pt(low.x + 2, 14), 1.8), c.metal);
          g.plate(Pt(low.x + 2, 16), 13);
        },
        stands: const [Pt(-46, 0), Pt(58, 118)],
      ),
    ],
  ),
  'hack_squat': _lift(
    _frontSquatHit,
    _onSled(foot: const Pt(30, 22)),
    effort: Effort.back,
    kit: [
      _SideKit(
        back: (g, q) {
          final pen = g.pen, c = g.colors;
          final d = dir(-24), low = const Pt(-2, 12);
          pen(bar(const Pt(-88, 3), const Pt(60, 3), 5), c.frame);
          pen(bar(low, low + d * 190, 5), c.frame);
          pen(bar(const Pt(-76, 3), low + d * 168, 5), c.frame);
          pen(bar(const Pt(20, 11), const Pt(58, 28), 5), c.pad2);
        },
        mid: (g, q) {
          final c = g.colors;
          g.pen(bar(_onTorso(q, -4, -17), _onTorso(q, 70, -17), 8), c.pad);
          g.pen(bar(_onTorso(q, -4, -20), _onTorso(q, 70, -20), 3), c.pad2);
          g.plate(_onTorso(q, 20, -32), 14);
        },
        front: (g, q) => g.pen(
          bar(_onTorso(q, 56, -12), _onTorso(q, 57, 8), 7),
          g.colors.pad,
        ),
        stands: const [Pt(-88, 0), Pt(62, 190)],
      ),
    ],
  ),
  'pendulum_squat': _lift(
    _frontSquatHit,
    _onSled(tilt: -16, back: -18, foot: const Pt(24, 20)),
    effort: Effort.back,
    kit: [
      _SideKit(
        back: (g, q) {
          final pen = g.pen, c = g.colors;
          const pivot = Pt(-58, 196);
          pen(bar(const Pt(-96, 3), const Pt(56, 3), 5), c.frame);
          pen(bar(const Pt(-82, 3), pivot, 5), c.frame);
          pen(bar(pivot, _onTorso(q, 30, -20), 5), c.frame);
          pen(bar(const Pt(14, 10), const Pt(52, 22), 5), c.pad2);
          g.plate(_onTorso(q, 10, -36), 16);
          pen(disc(pivot, 5), c.gear2);
        },
        mid: (g, q) {
          final c = g.colors;
          g.pen(bar(_onTorso(q, -4, -17), _onTorso(q, 70, -17), 8), c.pad);
          g.pen(bar(_onTorso(q, -4, -20), _onTorso(q, 70, -20), 3), c.pad2);
        },
        front: (g, q) => g.pen(
          bar(_onTorso(q, 56, -12), _onTorso(q, 57, 8), 7),
          g.colors.pad,
        ),
        stands: const [Pt(-96, 0), Pt(56, 200)],
      ),
    ],
  ),
  'sissy_squat': _lift(
    const {_quads: 1, _abs: 0.3},
    _film([
      const _Still(0, Pt(1, 95), 0, arm: _Arm.turned(150, 110)),
      _Still(
        1,
        _onToes(11, 34) + dir(62) * 43 + dir(-38) * 44,
        -38,
        head: 26,
        leg: _Leg(_onToes(11, 34), heel: 34, toe: 34),
        arm: const _Arm.turned(92, 78),
      ),
    ]),
    effort: Effort.back,
  ),
  'pistol_squat': _lift(
    const {_quads: 1, _glutes: 1, _hams: 0.4, _abs: 0.3},
    _film([
      const _Still(
        0,
        Pt(1, 95),
        0,
        leg2: _Leg.turned(155, 160),
        leg: _Leg(_foot),
        arm: _Arm.turned(120, 110),
      ),
      _Still(
        1,
        _stand(36, 104),
        40,
        head: -24,
        leg2: const _Leg.turned(82, 80),
        leg: const _Leg(_foot),
        arm: const _Arm.turned(88, 84),
      ),
    ]),
    effort: Effort.back,
  ),
  'assisted_pistol_squat': _lift(
    const {_quads: 1, _glutes: 1, _hams: 0.4},
    _film([
      const _Still(
        0,
        Pt(1, 95),
        0,
        leg2: _Leg.turned(155, 160),
        leg: _Leg(_foot),
        arm: _Arm(Pt(56, 130)),
      ),
      _Still(
        1,
        _stand(30, 102),
        16,
        head: -8,
        leg2: const _Leg.turned(82, 80),
        leg: const _Leg(_foot),
        arm: const _Arm(Pt(58, 106)),
      ),
    ]),
    effort: Effort.back,
    kit: [_straps(const Pt(92, 220))],
  ),
  'sumo_squat': _lift(
    _wideHit,
    _sumo(
      const _Arm(Pt(5, 92), side: 1, upper: 24, fore: 26),
      const _Arm(Pt(5, 56), side: 1, upper: 24, fore: 26),
      12,
    ),
    effort: Effort.back,
  ),
  'barbell_sumo_squat': _lift(
    _wideHit,
    _sumo(_onShoulders, _onShoulders, 0),
    effort: Effort.back,
    kit: [_wideBack()],
  ),
  'dumbbell_sumo_squat': _lift(
    _wideHit,
    _sumo(_between, _between, 0),
    effort: Effort.back,
    kit: [_FaceKit(front: (g, q) => g.dumbbell(Pt(0, q.grip.y - 9), 90))],
  ),
  'kettlebell_sumo_squat': _lift(
    _wideHit,
    _sumo(_between, _between, 0),
    effort: Effort.back,
    kit: [_bell(both: true)],
  ),
  'wall_sit': _lift(
    const {_quads: 1, _glutes: 0.5, _hams: 0.3},
    (p) => _pose(
      p,
      Pt(0, lerp(66, 51, p)),
      0,
      leg: const Leg(Pt(44, 8)),
      arm: const Arm(Pt(30, 60)),
    ),
    effort: Effort.hold,
    kit: [_wall(-20)],
  ),
  'jump_squat': _lift(
    {..._squatHit, _calves: 0.6},
    _film([
      const _Still(0, Pt(1, 95), 0, arm: _Arm.turned(180, 170)),
      _Still(
        0.55,
        _stand(30, 78),
        42,
        head: -24,
        arm: const _Arm.turned(205, 190),
      ),
      const _Still(
        1,
        Pt(6, 122),
        2,
        leg: _Leg.turned(176, 186, point: 46),
        arm: _Arm.turned(40, 20),
      ),
    ]),
    tempo: (1.1, 0.12, 0.8, 0.3),
  ),
  'frog_jump': _lift(
    {..._squatHit, _calves: 0.6},
    _film([
      _Still(
        0,
        _stand(34, 104),
        48,
        head: -28,
        arm: const _Arm.turned(150, 160),
      ),
      const _Still(
        0.5,
        Pt(44, 112),
        18,
        leg: _Leg.turned(150, 200, point: 40),
        arm: _Arm.turned(70, 50),
      ),
      _Still(
        1,
        _stand(34, 104) + const Pt(84, 0),
        48,
        head: -28,
        leg: const _Leg(Pt(84, 8)),
        arm: const _Arm.turned(150, 160),
      ),
    ]),
    tempo: (0.9, 0.4, 0.9, 0.4),
    tell: 0.5,
  ),
  'box_jump': _lift(
    {..._squatHit, _calves: 0.6},
    _film([
      const _Still(0, Pt(1, 95), 0, arm: _Arm.turned(180, 170)),
      _Still(
        0.3,
        _stand(28, 72),
        42,
        head: -24,
        arm: const _Arm.turned(215, 200),
      ),
      const _Still(
        0.62,
        Pt(30, 128),
        20,
        leg: _Leg.turned(118, 196, point: 20),
        arm: _Arm.turned(70, 50),
      ),
      _Still(
        0.8,
        _stand(28, 72) + const Pt(54, 46),
        38,
        head: -24,
        leg: const _Leg(Pt(54, 54)),
        arm: const _Arm.turned(130, 110),
      ),
      const _Still(
        1,
        Pt(55, 141),
        0,
        leg: _Leg(Pt(54, 54)),
        arm: _Arm.turned(180, 170),
      ),
    ]),
    tempo: (1.6, 0.5, 1.4, 0.4),
    tell: 0.62,
    kit: [_block(36, 58, 46)],
  ),
  'lateral_box_jump': _lift(
    {..._squatHit, _calves: 0.6},
    _faces([
      _Face(
        0,
        shift: -42,
        right: const _Half(_Arm.turned(168, 176), _kneeFront, _ankleFront),
      ),
      _Face(
        0.5,
        hipY: 128,
        shift: -8,
        right: const _Half(_Arm.turned(110, 60), Pt(17, 100), Pt(12, 62)),
      ),
      _Face(
        1,
        hipY: 129,
        shift: 24,
        right: const _Half(_Arm.turned(168, 176), Pt(11, 85.5), Pt(12.5, 42)),
      ),
    ]),
    tempo: (1, 0.4, 1, 0.4),
    tell: 0.5,
    kit: [_boxFront(-4, 56, 34)],
  ),

  // ── Lunges ──
  'bodyweight_lunge': _lift(_lungeHit, _step(arm: _hips), effort: Effort.back),
  'barbell_lunge': _lift(
    _lungeHit,
    _step(
      arm: (s, _) => _onBack(s, s + const Pt(-9, 3), 0),
      load: (h) => _backBar(h, 4),
    ),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'overhead_lunge': _lift(
    {..._lungeHit, _front: 0.5, _sides: 0.5},
    _step(arm: (s, _) => Arm(s + const Pt(1, 62), z: 18)),
    effort: Effort.back,
    kit: [_bells(across: true)],
  ),
  'sandbag_lunge': _lift(
    _lungeHit,
    _step(
      arm: (s, _) => Arm(s + const Pt(20, -10), z: 10, upper: 27, fore: 30),
    ),
    effort: Effort.back,
    kit: [
      _SideKit(
        mid: (g, q) {
          final at = q.shoulder + const Pt(17, -2);
          g.pen(disc(at, 11), g.colors.gear);
          g.pen(disc(at + const Pt(-2, 2), 6), g.colors.gear2);
        },
      ),
    ],
  ),
  'walking_lunge': _lift(
    _lungeHit,
    _film([
      const _Still(
        0,
        Pt(0, 54),
        4,
        leg: _Leg(Pt(41, 8)),
        leg2: _Leg(Pt(-36, 20), heel: 60, toe: 60),
        arm: _Arm.turned(180, 178),
      ),
      const _Still(
        0.5,
        Pt(38, 95),
        2,
        leg: _Leg(Pt(41, 8)),
        leg2: _Leg.turned(130, 190),
        arm: _Arm.turned(180, 178),
      ),
      const _Still(
        1,
        Pt(82, 54),
        4,
        leg: _Leg(Pt(46, 20), heel: 60, toe: 60),
        leg2: _Leg(Pt(123, 8)),
        arm: _Arm.turned(180, 178),
      ),
    ]),
    tempo: (1.7, 0.4, 1.7, 0.4),
    kit: [_bells()],
  ),
  'reverse_lunge': _lift(
    _lungeHit,
    _step(back: true, arm: _hips),
    effort: Effort.back,
  ),
  'dumbbell_reverse_lunge': _lift(
    _lungeHit,
    _step(back: true),
    effort: Effort.back,
    kit: [_bells()],
  ),
  'barbell_reverse_lunge': _lift(
    _lungeHit,
    _step(
      back: true,
      arm: (s, _) => _onBack(s, s + const Pt(-9, 3), 0),
      load: (h) => _backBar(h, 4),
    ),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'curtsy_lunge': _lift(
    _wideHit,
    _faces([
      _Face.stand(0, const _Arm.turned(172, 178)),
      const _Face(
        1,
        hipY: 62,
        shift: 6,
        right: _Half(_Arm.turned(172, 178), Pt(20, 44), Pt(8, 8)),
        left: _Half(_Arm.turned(172, 178), Pt(-6, 24), Pt(-34, 14)),
      ),
    ]),
    effort: Effort.back,
    kit: [_pair()],
    behind: true,
  ),
  'static_lunge': _lift(
    _lungeHit,
    _step(from: 0.55),
    effort: Effort.back,
    kit: [_bells()],
  ),
  'split_squat': _lift(
    _lungeHit,
    _raisedFoot((s, _) => _down(s)),
    effort: Effort.back,
    kit: [_bench(from: -104, to: -64, top: 44), _bells()],
  ),
  'barbell_split_squat': _lift(
    _lungeHit,
    _raisedFoot(
      (s, _) => _onBack(s, s + const Pt(-8, 2), 0),
      load: (h) => _backBar(h, 8),
    ),
    effort: Effort.back,
    kit: [_bench(from: -104, to: -64, top: 44), _bar()],
  ),
  'jumping_lunge': _lift(
    {..._lungeHit, _calves: 0.6},
    _film([
      const _Still(
        0,
        Pt(0, 54),
        4,
        leg: _Leg(Pt(41, 8)),
        leg2: _Leg(Pt(-36, 20), heel: 60, toe: 60),
        arm: _Arm.turned(210, 120),
        arm2: _Arm.turned(140, 60),
      ),
      const _Still(
        0.5,
        Pt(0, 118),
        2,
        leg: _Leg.turned(176, 190, point: 30),
        leg2: _Leg.turned(182, 196, point: 30),
        arm: _Arm.turned(175, 110),
        arm2: _Arm.turned(175, 110),
      ),
      const _Still(
        1,
        Pt(0, 54),
        4,
        leg: _Leg(Pt(-36, 20), heel: 60, toe: 60),
        leg2: _Leg(Pt(41, 8)),
        arm: _Arm.turned(140, 60),
        arm2: _Arm.turned(210, 120),
      ),
    ]),
    tempo: (0.9, 0.35, 0.9, 0.35),
  ),
  'lateral_lunge': _lift(
    _wideHit,
    _toSide(const _Arm(Pt(6, 118), side: 1, upper: 25, fore: 26)),
    effort: Effort.back,
  ),
  'lateral_squat': _lift(
    _wideHit,
    _toSide(const _Arm(Pt(4, 118), side: 1, upper: 25, fore: 26), wide: true),
    effort: Effort.back,
    kit: [_bell(both: true)],
  ),
  'step_up': _lift(
    _lungeHit,
    _up((s, _) => _hips(s, 0)),
    tell: 0.25,
    kit: [_block(20, 56, 38)],
  ),
  'dumbbell_step_up': _lift(
    _lungeHit,
    _up((s, _) => _down(s)),
    tell: 0.25,
    kit: [_block(20, 56, 38), _bells()],
  ),

  // ── Hips back ──
  'dumbbell_deadlift': _lift(
    _pullHit,
    _raise(from: 0.12, z: 24),
    tell: 0,
    kit: [_bells(across: true)],
  ),
  'smith_deadlift': _lift(_pullHit, _raise(), tell: 0, kit: [_smith(_mid + 1)]),
  'trap_bar_deadlift': _lift(
    {..._pullHit, _quads: 0.8},
    _raise(upright: 16, x: 3),
    tell: 0,
    kit: [
      _SideKit(
        back: (g, q) => g.barbellFar(q.load),
        grip: (g, q) {
          final h = q.load, c = g.colors.metal;
          g.pen(
            bar(
              deep(h + const Pt(-26, 0), 20),
              deep(h + const Pt(26, 0), 20),
              3,
            ),
            c,
          );
          g.pen(
            bar(
              deep(h + const Pt(-26, 0), 20),
              deep(h + const Pt(-34, 0), 0),
              3,
            ),
            c,
          );
          g.pen(
            bar(deep(h + const Pt(26, 0), 20), deep(h + const Pt(34, 0), 0), 3),
            c,
          );
        },
        front: (g, q) => g.barbellNear(q.load),
        held: (q) => _round(q.load, 23),
      ),
    ],
  ),
  'sumo_deadlift': _lift(
    {..._pullHit, _quads: 0.8},
    _raise(upright: 20, x: 7, feet: 24, z: 8),
    tell: 0,
    kit: [_bar()],
  ),
  'rack_pull': _lift(
    _pullHit,
    _raise(from: 0.45),
    tell: 0,
    kit: [
      _SideKit(
        back: (g, _) {
          for (final x in const [-20.0, 36.0]) {
            g.pen(box(x, 0, 4.6, 190), g.colors.frame);
          }
          g.pen(box(-26, 0, 76, 4), g.colors.frame);
          g.pen(box(-18, 41, 56, 4.4), g.colors.gear2);
        },
        stands: const [Pt(-26, 0), Pt(50, 190)],
      ),
      _bar(),
    ],
  ),
  'band_deadlift': _lift(
    _pullHit,
    _raise(from: 0.1),
    tell: 0.4,
    kit: [_band(const Pt(9, 2))],
  ),
  'deadlift_high_pull': _lift(
    {..._pullHit, _traps: 1, _sides: 0.6},
    _film([..._pulled, _high(1)]),
    tempo: (1.3, 0.2, 1.3, 0.5),
    kit: [_bar()],
  ),
  'stiff_leg_deadlift': _lift(
    _hingeHit,
    _hinge(bend: 84, knees: 18),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'dumbbell_romanian_deadlift': _lift(
    _hingeHit,
    _hinge(),
    effort: Effort.back,
    kit: [_bells(across: true)],
  ),
  'smith_romanian_deadlift': _lift(
    _hingeHit,
    _hinge(),
    effort: Effort.back,
    kit: [_smith(_mid + 1)],
  ),
  'single_leg_deadlift': _lift(
    _hingeHit,
    _airplane,
    effort: Effort.back,
    kit: [_bells(across: true)],
  ),
  'barbell_single_leg_deadlift': _lift(
    _hingeHit,
    _airplane,
    effort: Effort.back,
    kit: [_bar()],
  ),
  'good_morning': _lift(
    const {_hams: 1, _lower: 1, _glutes: 0.6},
    _hinge(
      bend: 70,
      arm: (s, h, lean, _) =>
          Arm(_backBar(h, lean), upper: 25, fore: 27, side: 1, z: 20),
      load: (_, h, lean) => _backBar(h, lean),
    ),
    effort: Effort.back,
    kit: [_bar()],
  ),
  'cable_pull_through': _lift(
    const {_glutes: 1, _hams: 0.8, _lower: 0.4},
    (p) => _hinge(
      bend: 66,
      arm: (s, h, _, q) => Arm(
        Pt.mix(h + const Pt(13, -12), const Pt(-16, 52), q),
        z: 7,
        upper: 28,
      ),
    )(1 - p),
    tell: 0,
    kit: [_cable(const Pt(-76, 26), side: -1, end: _End.rope)],
  ),
  'kettlebell_swing': _lift(
    const {_glutes: 1, _hams: 1, _lower: 0.4, _front: 0.3},
    _film([
      _Still(
        0,
        _stand(4, 42),
        62,
        head: -24,
        arm: const _Arm.turned(214, 210, z: 6),
      ),
      const _Still(1, Pt(0, 95), -3, arm: _Arm.turned(98, 90, z: 6)),
    ]),
    tempo: (0.75, 0.15, 0.8, 0.1),
    kit: [_kettle()],
  ),
  'glute_bridge': _lift(_bridgeHit, _thrust(floor: true, hold: false)),
  'barbell_glute_bridge': _lift(
    _bridgeHit,
    _thrust(floor: true),
    kit: [_bar()],
  ),
  'partial_glute_bridge': _lift(
    _bridgeHit,
    _thrust(floor: true, from: 0.5),
    kit: [_bar()],
  ),
  'single_leg_glute_bridge': _lift(
    _bridgeHit,
    _thrust(floor: true, hold: false, one: true),
  ),
  'frog_pump': _lift(
    _bridgeHit,
    (p) {
      final q = _thrust(floor: true)(p);
      return _pose(
        p,
        q.hip,
        q.lean,
        head: q.head,
        leg: Leg(
          const Pt(26, 9),
          heel: -14,
          z: 4,
          knee: q.hip + dir(lerp(40, 62, p)) * 26,
        ),
        arm: q.arms.$1,
        load: q.load,
      );
    },
    kit: [
      _SideKit(grip: (g, q) => g.dumbbell(q.load + const Pt(0, 6), 0, k: 0.9)),
    ],
  ),
  'bodyweight_hip_thrust': _lift(
    _bridgeHit,
    _thrust(hold: false),
    kit: [_couch],
  ),
  'hip_thrust': _lift(_bridgeHit, _thrust(), kit: [_couch, _bar()]),
  'dumbbell_hip_thrust': _lift(
    _bridgeHit,
    _thrust(),
    kit: [
      _couch,
      _SideKit(grip: (g, q) => g.dumbbell(q.load + const Pt(0, 6), 0, k: 0.9)),
    ],
  ),
  'smith_hip_thrust': _lift(
    _bridgeHit,
    _thrust(),
    kit: [_smith(8, 0.8), _couch],
  ),
  'machine_hip_thrust': _lift(
    _bridgeHit,
    _thrust(),
    kit: [
      _couch,
      _SideKit(
        back: (g, q) {
          const pivot = Pt(-92, 40);
          g.pen(bar(const Pt(-96, 3), const Pt(60, 3), 5), g.colors.frame);
          g.pen(bar(const Pt(-92, 3), pivot, 5), g.colors.frame);
          g.pen(bar(deep(pivot, -20), deep(q.load, -20), 4), g.colors.frame);
          g.plate(deep(q.load + const Pt(18, 2), -24), 17);
        },
        grip: (g, q) => g.cylinder(
          deep(q.load, 14),
          -14,
          0.97,
          7,
          6,
          g.colors.pad,
          g.colors.pad2,
          2,
        ),
        stands: const [Pt(-98, 0), Pt(62, 60)],
      ),
    ],
  ),
  'single_leg_hip_thrust': _lift(
    _bridgeHit,
    _thrust(hold: false, one: true),
    kit: [_couch],
  ),
  'dumbbell_single_leg_hip_thrust': _lift(
    _bridgeHit,
    _thrust(one: true),
    kit: [
      _couch,
      _SideKit(grip: (g, q) => g.dumbbell(q.load + const Pt(0, 6), 0, k: 0.9)),
    ],
  ),
  'nordic_curl': _lift(
    const {_hams: 1, _glutes: 0.4, _calves: 0.3},
    _film([
      _kneelTall(0, 4, const _Arm.turned(150, 60)),
      _kneelTall(1, 62, const _Arm.turned(130, 60)),
    ]),
    effort: Effort.back,
    kit: [_roller((q) => const Pt(-40, 18))],
  ),
  'glute_ham_raise': _lift(
    const {_hams: 1, _glutes: 0.6, _lower: 0.4, _calves: 0.3},
    (p) {
      const knee = Pt(0, 84);
      final a = lerp(92, 6, p);
      return _pose(
        p,
        knee + dir(a) * 44,
        a,
        leg: const Leg(Pt(-43, 82), heel: 82),
        arm: Arm(
          _shoulder(knee + dir(a) * 44, a) + dir(a + 60) * 15 - dir(a) * 8,
          upper: 25,
          fore: 26,
        ),
      );
    },
    tell: 0.5,
    kit: [
      _SideKit(
        back: (g, _) {
          final c = g.colors;
          g.pen(box(-62, 1, 90, 4.4), c.frame);
          g.pen(bar(const Pt(-50, 3), const Pt(-50, 84), 5), c.frame);
          g.pen(bar(const Pt(8, 3), const Pt(8, 64), 5), c.frame);
          g.pen(box(-58, 54, 5, 46), c.pad2);
        },
        mid: (g, _) => g.pen(disc(const Pt(8, 70), 12), g.colors.pad),
        stands: const [Pt(-62, 0), Pt(30, 90)],
      ),
      _roller((q) => const Pt(-38, 92)),
    ],
  ),
  'reverse_hyperextension': _lift(
    const {_glutes: 1, _hams: 0.8, _lower: 0.8},
    _film([
      const _Still(
        0,
        Pt(0, 104),
        90,
        head: -10,
        leg: _Leg.turned(190, 186, point: 20),
        arm: _Arm(Pt(52, 76), upper: 27),
      ),
      const _Still(
        1,
        Pt(0, 104),
        90,
        head: -10,
        leg: _Leg.turned(268, 268, point: 30),
        arm: _Arm(Pt(52, 76), upper: 27),
      ),
    ]),
    kit: [_bench(from: -2, to: 72, top: 90.5)],
  ),
  'back_extension': _lift(
    const {_lower: 1, _glutes: 0.6, _hams: 0.6},
    _hyper,
    kit: [_roman],
  ),
  'weighted_back_extension': _lift(
    const {_lower: 1, _glutes: 0.6, _hams: 0.6},
    _hyper,
    kit: [_roman, _ballast(38, 17)],
  ),
  'machine_back_extension': _lift(
    const {_lower: 1, _glutes: 0.4},
    _film([
      const _Still(
        0,
        Pt(0, 57),
        48,
        head: -14,
        leg: _Leg(Pt(44, 14)),
        arm: _Arm.turned(160, 40, upper: 24, fore: 26),
      ),
      const _Still(
        1,
        Pt(0, 57),
        -24,
        head: 6,
        leg: _Leg(Pt(44, 14)),
        arm: _Arm.turned(100, -20, upper: 24, fore: 26),
      ),
    ]),
    kit: [
      _seat(high: 0),
      _stack(-66),
      _roller(
        (q) => _onTorso(q, 42, -17),
        hinge: (q) => q.hip - const Pt(4, 2),
        r: 6.5,
      ),
    ],
  ),

  // ── Legs on a machine ──
  'single_leg_press': _lift(
    _lungeHit,
    (p) {
      final q = _legPress.pose(p) as SidePose;
      return _pose(
        p,
        q.hip,
        q.lean,
        head: q.head,
        leg: q.legs.$1,
        leg2: const Leg(Pt(56, 10), z: -11, heel: -20),
        arm: q.arms.$1,
        load: q.load,
      );
    },
    effort: Effort.back,
    kit: [_press45],
  ),
  'leg_press_horizontal': _lift(
    const {_quads: 1, _glutes: 1, _hams: 0.4},
    _film([
      const _Still(
        0,
        Pt(-20, 50),
        -32,
        head: 12,
        leg: _Leg(Pt(64, 60), heel: -84, z: 11),
        arm: _Arm(Pt(-14, 42), z: 21, upper: 27, fore: 29),
      ),
      const _Still(
        1,
        Pt(8, 50),
        -32,
        head: 12,
        leg: _Leg(Pt(64, 60), heel: -84, z: 11),
        arm: _Arm(Pt(14, 42), z: 21, upper: 27, fore: 29),
      ),
    ]),
    tell: 1,
    effort: Effort.back,
    kit: [
      _seat(high: 72),
      _SideKit(
        back: (g, q) {
          g.pen(bar(const Pt(-60, 8), const Pt(84, 8), 4), g.colors.frame);
          _tower(g, 84, 1, (1 - q.angle) * 26, 120);
          g.pen(box(70, 30, 7, 58, 2), g.colors.pad2);
        },
        stands: const [Pt(-60, 0), Pt(110, 124)],
      ),
    ],
  ),
  'leg_extension': _lift(const {_quads: 1}, _kicks(), kit: _kickKit),
  'single_leg_extension': _lift(
    const {_quads: 1},
    _kicks(one: true),
    kit: _kickKit,
  ),
  'seated_leg_curl': _lift(
    const {_hams: 1, _calves: 0.3},
    _film([
      const _Still(
        0,
        Pt(0, 57),
        -14,
        leg: _Leg.turned(93, 92),
        arm: _Arm(Pt(14, 62), upper: 25, fore: 27, z: 22),
      ),
      const _Still(
        1,
        Pt(0, 57),
        -14,
        leg: _Leg.turned(93, 204),
        arm: _Arm(Pt(14, 62), upper: 25, fore: 27, z: 22),
      ),
    ]),
    tell: 0.6,
    kit: [
      _seat(),
      _stack(-66),
      _roller((q) => _shinPad(q, -9), hinge: _nearKnee),
      _SideKit(
        front: (g, _) => g.cylinder(
          const Pt(30, 66),
          -14,
          0.97,
          6,
          6,
          g.colors.pad,
          g.colors.pad2,
          2,
        ),
      ),
    ],
  ),
  'standing_leg_curl': _lift(
    const {_hams: 1, _calves: 0.3},
    _film([
      _Still(
        0,
        _stand(2, 6),
        14,
        leg: const _Leg.turned(182, 184),
        leg2: const _Leg(_foot),
        arm: const _Arm(Pt(42, 112)),
      ),
      _Still(
        1,
        _stand(2, 6),
        14,
        leg: const _Leg.turned(182, 288, point: 20),
        leg2: const _Leg(_foot),
        arm: const _Arm(Pt(42, 112)),
      ),
    ]),
    kit: [
      _stack(54, 1),
      _SideKit(
        back: (g, _) {
          g.pen(bar(const Pt(42, 112), const Pt(54, 112), 4), g.colors.metal);
          g.pen(box(12, 44, 7, 30, 3), g.colors.pad);
          g.pen(bar(const Pt(18, 58), const Pt(54, 58), 4), g.colors.frame);
        },
      ),
      _roller((q) => _shinPad(q, -9), hinge: _nearKnee),
    ],
  ),
  'hip_abduction': _lift(
    const {_glutes: 1},
    _knees(13, 36),
    kit: [_stool(high: 78), _kneePads(1)],
  ),
  'hip_adduction': _lift(
    const {_quads: 0.4, _hams: 0.8, _glutes: 0.5},
    _knees(36, 11),
    kit: [_stool(high: 78), _kneePads(-1)],
  ),
  'cable_hip_abduction': _lift(
    const {_glutes: 1},
    _legOut(28, 8),
    kit: [_ankleCable(-78)],
    behind: true,
  ),
  'cable_hip_adduction': _lift(
    const {_hams: 0.8, _quads: 0.4, _glutes: 0.5},
    _legOut(-6, 26),
    kit: [_ankleCable(78)],
  ),
  'lateral_leg_raise': _lift(
    const {_glutes: 1, _obliques: 0.3},
    _legOut(40, 0),
    behind: true,
  ),
  'lateral_band_walk': _lift(
    const {_glutes: 1, _quads: 0.5},
    _faces([
      const _Face(
        0,
        hipY: 76,
        shift: -10,
        right: _Half(_akimbo, Pt(21, 44), Pt(15, 8)),
        left: _Half(_akimbo, Pt(21, 44), Pt(15, 8)),
      ),
      const _Face(
        1,
        hipY: 72,
        shift: 8,
        right: _Half(_akimbo, Pt(30, 44), Pt(34, 8)),
        left: _Half(_akimbo, Pt(30, 42), Pt(33, 8)),
      ),
    ]),
    tempo: (0.8, 0.2, 0.8, 0.2),
    kit: [_kneeBand],
    behind: true,
  ),
  'clamshell': _lift(
    const {_glutes: 1},
    _faces([
      for (final (t, x) in const [(0.0, 13.0), (1.0, 42.0)])
        _Face(
          t,
          hipY: 0,
          roll: -90,
          shift: -20,
          rise: 18,
          right: const _Half(
            _Arm.turned(20, -60, fore: 24),
            Pt(6, -28),
            Pt(10, -46),
          ),
          left: _Half(
            const _Arm(Pt(14, 26), upper: 25, fore: 25),
            Pt(x, x > 20 ? -18 : -26),
            const Pt(4, -46),
          ),
        ),
    ]),
    behind: true,
  ),
  'fire_hydrant': _lift(
    const {_glutes: 1, _obliques: 0.3},
    _film([
      const _Still(0, _four, _fourLean, head: -10, leg: _kneel, arm: _palm),
      const _Still(
        1,
        _four,
        _fourLean,
        head: -10,
        leg: _Leg.turned(196, 264, point: 60, upper: 16, z: 40),
        leg2: _kneel,
        arm: _palm,
      ),
    ]),
  ),
  'glute_kickback': _lift(
    const {_glutes: 1, _hams: 0.5},
    _film([
      const _Still(0, _four, _fourLean, head: -10, leg: _kneel, arm: _palm),
      const _Still(
        1,
        _four,
        _fourLean,
        head: -14,
        leg: _Leg.turned(272, 352, point: 10),
        leg2: _kneel,
        arm: _palm,
      ),
    ]),
  ),
  'cable_kickback': _lift(
    const {_glutes: 1, _hams: 0.5},
    _kickBack(46),
    kit: [
      _cable(
        const Pt(62, 22),
        end: _End.handle,
        to: (q) => deep(q.legs.$1.ankle, 9),
      ),
    ],
  ),
  'machine_kickback': _lift(
    const {_glutes: 1, _hams: 0.5},
    _kickBack(54),
    kit: [
      _stack(66, 1),
      _SideKit(
        back: (g, _) {
          g.pen(bar(const Pt(40, 112), const Pt(66, 112), 4), g.colors.metal);
          g.pen(box(30, 82, 7, 34, 3), g.colors.pad);
          g.pen(bar(const Pt(36, 96), const Pt(66, 96), 4), g.colors.frame);
        },
      ),
      _roller((q) => q.legs.$1.ankle + const Pt(-7, 10), hinge: (q) => q.hip),
    ],
  ),

  // ── Calves ──
  'bodyweight_calf_raise': _lift(_calfHit, _toes(arm: _hips), kit: [_ledge]),
  'barbell_calf_raise': _lift(
    _calfHit,
    _toes(
      arm: (s, _) => _onBack(s, s + const Pt(-8, 3), 0),
      load: (h) => _backBar(h, 1),
    ),
    kit: [_ledge, _bar()],
  ),
  'smith_calf_raise': _lift(
    _calfHit,
    _toes(
      arm: (s, _) => _onBack(s, s + const Pt(-8, 3), 0),
      load: (h) => _backBar(h, 1),
    ),
    kit: [_ledge, _smith(4)],
  ),
  'machine_calf_raise': _lift(
    _calfHit,
    _toes(arm: (s, _) => Arm(s + const Pt(16, 2), upper: 26, fore: 27, z: 20)),
    kit: [
      _ledge,
      _stack(58, 1, 190),
      _SideKit(
        back: (g, q) {
          final s = q.shoulder;
          g.pen(bar(Pt(60, s.y + 10), s + const Pt(-4, 9), 5), g.colors.frame);
        },
        front: (g, q) {
          final s = q.shoulder;
          g.pen(
            bar(
              deep(s, 12) + const Pt(-9, 8),
              deep(s, 12) + const Pt(14, 8),
              8,
            ),
            g.colors.pad,
          );
        },
        held: (q) => [q.shoulder + const Pt(0, 14)],
      ),
    ],
  ),
  'single_leg_calf_raise': _lift(
    _calfHit,
    _toes(one: true, arm: _hips),
    kit: [_ledge],
  ),
  'dumbbell_single_leg_calf_raise': _lift(
    _calfHit,
    _toes(one: true),
    kit: [_ledge, _bells(both: false)],
  ),
  'barbell_single_leg_calf_raise': _lift(
    _calfHit,
    _toes(
      one: true,
      arm: (s, _) => _onBack(s, s + const Pt(-8, 3), 0),
      load: (h) => _backBar(h, 1),
    ),
    kit: [_ledge, _bar()],
  ),
  'seated_calf_raise': _lift(
    _calfHit,
    (p) {
      final a = lerp(-14, 34, p), foot = _onToes(48, a) + const Pt(0, 12);
      return _pose(
        p,
        const Pt(0, 62),
        4,
        leg: Leg(foot, heel: a, toe: a),
        arm: Arm(Pt(36, lerp(80, 88, p)), z: 18, upper: 28, fore: 30),
        load: foot + const Pt(-2, 52),
      );
    },
    kit: [
      _seat(high: 0, wide: 26),
      _block(44, 34, 11.4),
      _SideKit(
        back: (g, q) {
          const pivot = Pt(88, 46);
          g.pen(bar(const Pt(88, 3), pivot, 5), g.colors.frame);
          g.pen(bar(deep(pivot, -16), deep(q.load, -16), 4), g.colors.frame);
          g.plate(deep(q.load + const Pt(22, 2), -20), 14);
          g.pen(box(76, 0, 26, 4), g.colors.frame);
        },
        front: (g, q) => g.pen(
          bar(
            deep(q.load, 12) + const Pt(-16, 1),
            deep(q.load, 12) + const Pt(4, 1),
            9,
          ),
          g.colors.pad,
        ),
        stands: const [Pt(102, 0)],
      ),
    ],
  ),
  'calf_press': _lift(_calfHit, (p) {
    const hip = Pt(0, 36);
    final foot = hip + dir(53) * 84;
    final a = lerp(-22, 30, p);
    return _pose(
      p,
      hip,
      -46,
      head: 12,
      leg: Leg(foot, heel: -135 + a, toe: a * 0.5, z: 11),
      arm: const Arm(Pt(6, 30), z: 21, upper: 29),
      load: foot + dir(45) * lerp(-3, 7, p),
    );
  }, kit: [_press45]),
};

// ── Parts that only the legs need ──

const _between = _Arm(Pt(5, 90), side: 1, upper: 29, fore: 32);
const _onShoulders = _Arm.turned(160, 20, upper: 27, fore: 30);
const _akimbo = _Arm.turned(140, 215, upper: 28, fore: 24);

/// Feet wide and knees out. The hands go down with the hips.
FrontPose Function(double) _sumo(_Arm from, _Arm to, double fall) => (p) {
  final hip = lerp(92, 54, p);
  final low = lerp(0, 1, p) * 38;
  _Arm at(_Arm a) => a.at == null
      ? a
      : _Arm(
          Pt(a.at!.x, a.at!.y - (fall == 0 ? low + 2 : 0)),
          side: a.side,
          upper: a.upper,
          fore: a.fore,
        );
  return _faces([
    _Face(
      0,
      hipY: hip,
      right: _Half(
        at(p < 0.5 ? from : to).at == null
            ? from
            : _Arm(
                Pt.mix(at(from).at!, at(to).at!, fall == 0 ? 0 : p),
                side: from.side,
                upper: from.upper,
                fore: from.fore,
              ),
        Pt(lerp(25, 40, p), lerp(51, 46, p)),
        const Pt(32, 8),
      ),
    ),
    _Face(
      1,
      hipY: hip,
      right: _Half(from, Pt(lerp(25, 40, p), 46), const Pt(32, 8)),
    ),
  ])(0);
};

/// A bar that lies behind the neck, from the front.
_FaceKit _wideBack([double half = 78]) => _Kit(
  back: (g, q) => g.barbellWide(q.shoulder.y + 6, half),
  held: (q) => [Pt(half, q.shoulder.y + 28), Pt(-half, q.shoulder.y - 17)],
);

FrontPose Function(double) _toSide(_Arm arm, {bool wide = false}) => _faces([
  _Face(
    0,
    hipY: wide ? 86 : 95,
    right: _Half(
      arm,
      wide ? const Pt(22, 48) : _kneeFront,
      wide ? const Pt(38, 8) : _ankleFront,
    ),
    left: _Half(
      arm,
      wide ? const Pt(22, 48) : _kneeFront,
      wide ? const Pt(38, 8) : _ankleFront,
    ),
  ),
  _Face(
    1,
    hipY: 56,
    shift: wide ? 22 : 40,
    right: _Half(_sink(arm), const Pt(24, 46), Pt(wide ? 16 : 18, 8)),
    left: _Half(_sink(arm), Pt(wide ? 38 : 34, 32), Pt(wide ? 60 : 52.5, 8)),
  ),
]);

_Arm _sink(_Arm a) =>
    _Arm(a.at! + const Pt(0, -39), side: a.side, upper: a.upper, fore: a.fore);

_FaceKit _boxFront(double x, double wide, double high) => _Kit(
  back: (g, _) {
    g.pen(box(x - 3, 0, wide, high + 3), g.colors.gear2);
    g.pen(box(x, 0, wide, high), g.colors.gear);
  },
  stands: [Pt(x, 0), Pt(x + wide, high)],
);

/// Up onto a box: the near foot is on it already.
SidePose Function(double) _up(Arm Function(Pt s, double p) arm) => (p) {
  final hip = Pt(
    keys(p, [(0, -4), (0.5, 24), (1, 42)]),
    keys(p, [(0, 92), (0.5, 108), (1, 133)]),
  );
  final lean = keys(p, [(0, 12), (0.5, 20), (1, 0)]);
  final off = _onToes(0, lerp(0, 50, clamp01(p * 2.4)));
  return _pose(
    p,
    hip,
    lean,
    leg: const Leg(Pt(40, 46)),
    leg2: p < 0.42
        ? Leg(off, heel: lerp(0, 50, p * 2.4), toe: lerp(0, 50, p * 2.4))
        : Leg(
            Pt.mix(off, const Pt(42, 46), ease((p - 0.42) / 0.58)) +
                Pt(-8 * sin(pi * (p - 0.42) / 0.58), 0),
            heel: lerp(50, 0, (p - 0.42) / 0.58),
          ),
    arm: arm(_shoulder(hip, lean), p),
  );
};

/// One leg goes back as the chest goes down.
final _airplane = _film([
  _Still(
    0,
    _stand(0, 2),
    2,
    leg2: const _Leg.turned(180, 184),
    leg: const _Leg(_foot),
    arm: const _Arm.turned(178, 176, z: 20),
  ),
  _Still(
    1,
    _stand(6, 20),
    82,
    head: -18,
    leg2: const _Leg.turned(262, 266, point: 10),
    leg: const _Leg(_foot),
    arm: const _Arm.turned(182, 182, z: 20),
  ),
]);

/// What is pulled from the floor, up to the hips: for the fast lifts.
final _pulled = [
  _Still(0, _stand(12, 70), 62, head: -30, arm: const _Arm(Pt(9, 23), z: 22)),
  _Still(0.3, _stand(1, 42), 54, head: -22, arm: const _Arm(Pt(9, 48), z: 22)),
  _Still(
    0.55,
    _stand(10, 18),
    12,
    head: -6,
    arm: const _Arm(Pt(13, 84), z: 22),
  ),
];
_Still _high(double t) => _Still(
  t,
  _onToes(11, 30) + const Pt(0, 87),
  -4,
  leg: _Leg(_onToes(11, 30), heel: 30, toe: 30),
  arm: const _Arm(Pt(18, 150), z: 24, upper: 22, fore: 27, side: -1),
);

final _couch = _bench(from: -84, to: -36, top: 36);
final _ledge = _Kit<SidePose>(
  back: (g, _) {
    g.pen(box(7, 0, 42, 12.2), g.colors.gear2);
    g.pen(box(2, 0, 42, 11.4), g.colors.gear);
  },
  stands: const [Pt(49, 0)],
);

/// Kneeling with a straight body that leans forward by [a].
_Still _kneelTall(
  double t,
  double a,
  _Arm arm, {
  double? lean,
  double head = 0,
}) => _Still(
  t,
  const Pt(0, 8) + dir(a) * 44,
  lean ?? a,
  head: head,
  leg: const _Leg(Pt(-41, 9), heel: 84, toe: 60),
  arm: arm,
);

final _hyper = _film([
  _Still(
    0,
    const Pt(0, 92),
    128,
    head: -12,
    leg: _Leg(const Pt(0, 92) + dir(222) * 86, heel: 44),
    arm: const _Arm.turned(120, 20, upper: 23, fore: 25),
  ),
  _Still(
    1,
    const Pt(0, 92),
    46,
    head: -6,
    leg: _Leg(const Pt(0, 92) + dir(222) * 86, heel: 44),
    arm: const _Arm.turned(60, -60, upper: 23, fore: 25),
  ),
]);
final _roman = _Kit<SidePose>(
  back: (g, _) {
    final c = g.colors;
    g.pen(bar(const Pt(-76, 3), const Pt(36, 3), 5), c.frame);
    g.pen(bar(const Pt(20, 3), const Pt(4, 74), 5), c.frame);
    g.pen(bar(const Pt(-66, 16), const Pt(4, 74), 5), c.frame);
    g.pen(bar(const Pt(-78, 24), const Pt(-54, 4), 5), c.pad2);
  },
  mid: (g, _) =>
      g.pen(bar(const Pt(-10, 68), const Pt(12, 90), 11), g.colors.pad),
  stands: const [Pt(-78, 0), Pt(36, 0)],
);

_SideKit _stack(double x, [double side = -1, double high = 150]) => _Kit(
  back: (g, q) => _tower(g, x, side, q.angle * 26, high),
  stands: [Pt(x + side * 27, 0), Pt(x, high + 4)],
);

Pt _nearKnee(SidePose q) =>
    q.legs.$1.knee ?? joint(q.hip, q.legs.$1.ankle, 44, 43, 1);

/// Just above the ankle, [out] to the front of the shin.
Pt _shinPad(SidePose q, double out) {
  final k = _nearKnee(q), d = (q.legs.$1.ankle - k).unit;
  return q.legs.$1.ankle - d * 5 + d.front * out;
}

SidePose Function(double) _kicks({bool one = false}) => _film([
  _Still(
    0,
    const Pt(0, 57),
    -12,
    leg: const _Leg.turned(93, 190),
    leg2: one ? const _Leg.turned(93, 190) : null,
    arm: const _Arm(Pt(2, 46), upper: 27, fore: 29, z: 22),
  ),
  _Still(
    1,
    const Pt(0, 57),
    -12,
    leg: const _Leg.turned(91, 92),
    leg2: one ? const _Leg.turned(93, 190) : null,
    arm: const _Arm(Pt(2, 46), upper: 27, fore: 29, z: 22),
  ),
]);
final _kickKit = [
  _seat(wide: 46),
  _stack(-66),
  _roller((q) => _shinPad(q, 9), hinge: _nearKnee),
];

SidePose Function(double) _kickBack(double out) => _film([
  _Still(
    0,
    _stand(2, 8),
    24,
    head: -14,
    leg: const _Leg.turned(172, 178),
    leg2: const _Leg(_foot),
    arm: const _Arm(Pt(48, 112)),
  ),
  _Still(
    1,
    _stand(4, 10),
    30,
    head: -18,
    leg: _Leg.turned(180 + out, 184 + out),
    leg2: const _Leg(_foot),
    arm: const _Arm(Pt(48, 112)),
  ),
]);

FrontPose Function(double) _knees(double from, double to) => _faces([
  _Face(0, hipY: 57, right: _Half(_atSides, Pt(from, 46), Pt(from + 1, 8))),
  _Face(1, hipY: 57, right: _Half(_atSides, Pt(to, 46), Pt(to + 1, 8))),
]);
const _atSides = _Arm(Pt(27, 50), side: -1, upper: 28, fore: 30);

_FaceKit _kneePads(double side) => _Kit(
  front: (g, q) {
    for (final s in const [1.0, -1.0]) {
      final k = q.knee!;
      g.pen(box(s * (k.x + side * 9) - 3, k.y - 16, 6, 24, 3), g.colors.pad2);
    }
  },
);

FrontPose Function(double) _legOut(double to, double from) => _faces([
  for (final (t, a) in [(0.0, from), (1.0, to)])
    _Face(
      t,
      right: _Half(
        _akimbo,
        const Pt(9.4, 95) + dir(180 - a) * 43.5,
        const Pt(9.4, 95) + dir(180 - a) * 86,
      ),
      left: const _Half(_akimbo, _kneeFront, Pt(10, 8)),
    ),
]);

_FaceKit _ankleCable(double x) => _Kit(
  back: (g, q) {
    final s = x.sign, at = Pt(x, 14);
    _tower(
      g,
      x + 4 * s,
      s,
      ((at - q.ankle!).length * 0.5 - 16).clamp(0, 60).toDouble(),
    );
    g.pen(bar(at, q.ankle! + const Pt(0, 5), 1.4), g.colors.metal);
    g.pen(disc(at, 4.4), g.colors.gear2);
  },
  front: (g, q) => g.pen(
    bar(q.ankle! + const Pt(-4, 5), q.ankle! + const Pt(4, 5), 4),
    g.colors.gear,
  ),
  stands: [Pt(x + 32 * x.sign, 206)],
);

final _kneeBand = _Kit<FrontPose>(
  front: (g, q) {
    final a = q.world(q.knee!), b = q.world(q.half(-1).knee!.flip(-1));
    g.pen(bar(a + const Pt(4, 4), b + const Pt(-4, 4), 4.4), g.colors.gear);
  },
);

/// The sled of the leg press.
final _press45 = _Kit<SidePose>(
  back: (g, q) => _legPress.back!(g, q),
  mid: (g, q) => _legPress.mid!(g, q),
  front: (g, q) => _legPress.front!(g, q),
  stands: const [Pt(-66, 0), Pt(108, 118)],
);
