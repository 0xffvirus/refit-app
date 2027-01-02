import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import '../services/pet_service.dart';
import '../services/sounds.dart';

/// Everything that moves on him. Each follows its target on its own spring.
enum Joint {
  x,
  y, // off the ground
  sq, // squash: below 1 is lower and wider
  lean,
  head,
  sn, // body, head and snout angles
  eN,
  eF, // near and far ear, 1 is up
  lid,
  lt,
  low, // upper lid, its tilt, lower lid
  px,
  py, // pupils
  mo,
  sm, // open mouth, smile
  oh, // a round mouth
  smirk, // one side of his mouth up
  tongue, // the tip of it out
  joy, // both eyes shut from below, by his smile
  wink, // the same, the near one only
  brow, // brows up
  pupil, // above 0 is bigger
  nx,
  ny,
  fx,
  fy, // near and far hand
  no,
  fo,
  ix, // open hands, pointing finger
  nb,
  fb, // which way the elbows bend
  tail,
  wag,
  sit,
  walk,
  air,
  curl, // asleep
  hold,
  hr, // the thing in his paws, and how it is tipped
}

typedef Pose = Map<Joint, double>;

typedef Frame = (int ms, Pose pose, VoidCallback? also);

/// What he keeps doing.
enum Habitually {
  idle,
  sit,
  hold,
  read,
  write,
  sleep,
  run,
  cheer,
  think,
  listen,

  /// A bar on his shoulders, with the plates of [Pet.load].
  lift,

  /// Turns the wheel under him, see [Pet.turn].
  turn,

  /// Holds his sleep mask over his eyes.
  hide,
}

/// What he does once.
enum PetAct {
  drink,
  eat,
  gym,
  stretch,
  hop,
  cheer,
  yawn,
  nod,
  poke,
  wave,
  lift,

  /// Chest out and paws on his hips, after something that was hard.
  proud,
  surprise,

  /// A wink, with the tip of his tongue out.
  tease,

  /// Nods off and catches himself.
  doze,
}

/// The pet: his pose, his springs and what he is busy with. `PetView` moves
/// and draws him.
class Pet extends ChangeNotifier {
  Pet({
    required this.x,
    required this.y,
    this.scale = 1,
    this.flip = false,
    this.shadow = true,
    this.tail = true,
    this.instead = 'plant',
    this.insteadSize = 1,
  }) {
    _snap();
  }

  /// Where his feet are, in the coordinates of the scene.
  double x, y;
  double scale;
  bool flip;
  final bool shadow, tail;

  /// The object that stands here when he is small or off. Null when the scene
  /// already shows one.
  String? instead;
  final double insteadSize;

  PetMode mode = PetMode.full;
  Outfit outfit = Outfit.none;

  /// Reduced motion: he changes pose without moving in between.
  bool _calm = false;
  bool get calm => _calm;
  set calm(bool value) {
    if (value == _calm) return;
    _calm = value;
    if (value) _now.addAll(_target);
  }

  static const Pose rest = {
    Joint.x: 0, Joint.y: 0, Joint.sq: 1, Joint.lean: 0, Joint.head: 0, //
    Joint.sn: 0, Joint.eN: 1, Joint.eF: 0.22, Joint.lid: 0.74, Joint.lt: 0,
    Joint.low: 0, Joint.px: 0.3, Joint.py: 0.1, Joint.mo: 0, Joint.sm: 0.7,
    Joint.nx: 24, Joint.ny: -66, Joint.fx: 46, Joint.fy: -68, Joint.no: 0,
    Joint.fo: 0, Joint.ix: 0, Joint.nb: 1, Joint.fb: -1, Joint.tail: 0,
    Joint.wag: 0, Joint.sit: 0, Joint.walk: 0, Joint.air: 0, Joint.curl: 0,
    Joint.hold: 0, Joint.hr: 0, Joint.oh: 0, Joint.smirk: 0, Joint.tongue: 0,
    Joint.joy: 0, Joint.wink: 0, Joint.brow: 0, Joint.pupil: 0,
  };

  /// Stiffness and damping. Ears and tail are looser, so they follow through
  /// after the body stops.
  static const _springs = <Joint, (double, double)>{
    Joint.eN: (90, 8), Joint.eF: (75, 7), Joint.tail: (50, 6), //
    Joint.lid: (500, 40), Joint.low: (300, 30), Joint.px: (260, 30),
    Joint.py: (260, 30), Joint.y: (240, 22), Joint.sq: (300, 15),
    Joint.mo: (400, 30), Joint.curl: (600, 48), Joint.no: (320, 28),
    Joint.fo: (320, 28), Joint.oh: (400, 30), Joint.smirk: (300, 26), //
    Joint.tongue: (300, 20), Joint.joy: (420, 36), Joint.wink: (420, 36),
    Joint.brow: (260, 18), Joint.pupil: (300, 24),
  };

  final _random = Random();
  final Map<Joint, double> _now = {...rest};
  final Map<Joint, double> _speed = {for (final j in Joint.values) j: 0};

  double operator [](Joint j) => _now[j]!;
  double speed(Joint j) => _speed[j]!;

  late double time = _random.nextDouble() * 9;
  double _blink = 2, _glance = 1;
  (double, double) _looking = (0.3, 0.1);
  Offset? _gaze;

  Pose Function(double time) _pose = ((_) => const {});
  Pose _over = const {};

  /// What he holds, and its scale.
  (String, double)? item;

  /// What his near hand holds by itself: a pen, or a phone at his ear.
  (String, double)? tool;

  /// What stands there in his place right now.
  late String? thing = instead;
  double thingTime = 1;
  double thingTilt = 0;

  /// The discs on each side of his bar, heaviest first, and how far the ones
  /// from [newPlates] on have slid in.
  List<double> plates = const [];
  int newPlates = 0;
  double plateTime = 1;

  /// True while the bar is on his shoulders.
  bool lifting = false;
  Habitually? _doing;
  double _turned = 0;

  List<Frame> _frames = const [];
  int _next = 0;
  double _played = 0;
  Completer<void>? _done;
  bool _gone = false;

  /// Never in the middle of a surprise.
  bool get blinking => _blink < 0.13 && !calm && this[Joint.brow] < 0.7;
  bool get asleep => this[Joint.curl] > 0.5;
  bool get busy => _done != null || thingTime < 1 || plateTime < 1;

  /// True when he himself is on screen.
  bool get here =>
      mode == PetMode.full ||
      mode == PetMode.small ||
      (instead != null && mode != PetMode.off);

  /// Where he is drawn: smaller and beside the object in the small mode.
  ({double x, double scale}) get placed => switch (mode) {
    PetMode.small when instead != null => (
      x: x + 78 * scale,
      scale: scale * 0.52,
    ),
    PetMode.small => (x: x, scale: scale * 0.62),
    _ => (x: x, scale: scale),
  };

  // ── Asking him for things ──

  /// The same as [be], but does not interrupt him when he already does it.
  void keep(Habitually what) {
    if (_doing != what) be(what);
  }

  void be(Habitually what, {String? item, double size = 0.8}) {
    _doing = what;
    _finish();
    _over = const {};
    this.item = switch (what) {
      Habitually.read => (item ?? 'bookOpen', 0.86),
      Habitually.write => ('pad', 0.72),
      Habitually.hold => (item!, size),
      Habitually.hide => ('mask', 1),
      _ => null,
    };
    tool = switch (what) {
      Habitually.write => ('pen', 0.5),
      Habitually.listen => ('phone', 0.46),
      _ => null,
    };
    lifting = what == Habitually.lift;
    thing =
        item ??
        switch (what) {
          Habitually.read => 'bookOpen',
          Habitually.sleep => 'moon',
          Habitually.lift => 'plates',
          Habitually.turn => 'scales',
          Habitually.hide => 'lock',
          _ => instead,
        };
    _pose = switch (what) {
      Habitually.idle => (_) => const {},
      Habitually.sit => (_) => const {
        Joint.sit: 1, Joint.nx: 34, Joint.ny: -50, Joint.fx: 60, //
        Joint.fy: -52, Joint.eF: 0.3,
      },
      Habitually.hold => (_) => const {
        Joint.hold: 1, Joint.nx: 50, Joint.ny: -92, Joint.fx: 92, //
        Joint.fy: -94, Joint.px: 0.5, Joint.py: 0.5,
      },
      Habitually.read => (t) => {
        Joint.hold: 1, Joint.sit: 1, Joint.nx: 42, Joint.ny: -74, //
        Joint.fx: 108, Joint.fy: -76, Joint.sn: 18, Joint.head: 8,
        Joint.lid: 0.6, Joint.px: sin(t * 1.6) * 0.5 + 0.2,
        Joint.py: 0.9, Joint.eF: 0.1,
      },
      Habitually.write => (t) => {
        Joint.hold: 1, Joint.sit: 1, Joint.nx: 62 + sin(t * 7) * 4, //
        Joint.ny: -92 + sin(t * 3.1) * 4, Joint.fx: 104, Joint.fy: -62,
        Joint.sn: 16, Joint.head: 8, Joint.lid: 0.66, Joint.px: 0.6,
        Joint.py: 0.9, Joint.eF: 0.3,
      },
      Habitually.think => (t) => {
        Joint.nx: 52, Joint.ny: -134, Joint.nb: 1, Joint.no: 0.2, //
        Joint.fx: 52, Joint.fy: -84, Joint.head: -5, Joint.sn: -4,
        Joint.px: 0.7, Joint.py: -0.8, Joint.lid: 0.9, Joint.sm: 0.1,
        Joint.eF: 0.5 + sin(t * 1.1) * 0.2, Joint.tail: 0.4,
      },
      Habitually.listen => (_) => const {
        Joint.nx: -48, Joint.ny: -186, Joint.no: 0.7, Joint.nb: -1, //
        Joint.head: 6, Joint.lean: 5, Joint.eN: 1.06, Joint.eF: 1,
        Joint.lid: 0.95, Joint.px: 0.9, Joint.py: 0, Joint.sm: 0.5,
      },
      Habitually.sleep => (_) => const {
        Joint.curl: 1, Joint.lid: 0, Joint.eN: 0.42, Joint.eF: 0, //
        Joint.sn: 8, Joint.sm: 0.5,
      },
      Habitually.run => (t) => {
        Joint.walk: 1, Joint.lean: 9, Joint.nx: 30 + sin(t * 11) * 34, //
        Joint.ny: -84 - cos(t * 11) * 10, Joint.fx: 52 - sin(t * 11) * 34,
        Joint.fy: -88, Joint.px: 0.9, Joint.py: 0, Joint.lid: 0.85,
        Joint.y: -sin(t * 11).abs() * 9, Joint.eN: 0.86, Joint.eF: 0.5,
        Joint.tail: 0.5, Joint.sm: 1,
      },
      Habitually.cheer => (_) => _cheering,
      Habitually.hide => (_) => const {
        Joint.hold: 1, Joint.nx: -30, Joint.ny: -184, Joint.nb: 1, //
        Joint.fx: 68, Joint.fy: -188, Joint.fb: -1, Joint.lid: 0.9,
        Joint.sm: 0.9, Joint.eF: 0.3,
      },
      Habitually.lift => (_) => mode == PetMode.full ? _carrying : const {},
      Habitually.turn => (_) {
        final a = _turned * 0.9;
        return {
          Joint.nx: 64 + sin(a) * 22, Joint.ny: 24 - max(0, cos(a)) * 22, //
          Joint.fx: 100 - sin(a) * 22, Joint.fy: 24 - max(0, -cos(a)) * 22,
          Joint.no: 0.3, Joint.fo: 0.3, Joint.lean: 20, Joint.head: 2,
          Joint.sn: 14, Joint.py: 0.8, Joint.px: 0.6, Joint.lid: 0.8,
          Joint.eF: 0.4,
        };
      },
    };
    if (calm) _snap();
  }

  /// He sinks a little under more.
  Pose get _carrying {
    final k = (plates.fold(0.0, (sum, p) => sum + p) / 90).clamp(0.0, 1.0);
    return {
      Joint.nx: -76, Joint.ny: -148, Joint.fx: 98, Joint.fy: -148, //
      Joint.fb: -1, Joint.sq: 1 - 0.07 * k, Joint.lid: 0.7 - 0.18 * k,
      Joint.lt: 10 * k, Joint.sm: 0.5 - 0.9 * k, Joint.px: 0.1, Joint.py: 0.1,
    };
  }

  /// Changes what is on each side of his bar.
  void load(List<double> plates) {
    if (listEquals(plates, this.plates)) return;
    final before = this.plates;
    var same = 0;
    while (same < min(plates.length, before.length) &&
        plates[same] == before[same]) {
      same++;
    }
    double sum(List<double> of) => of.fold(0.0, (sum, p) => sum + p);
    final more = sum(plates) > sum(before);
    this.plates = plates;
    newPlates = same;
    plateTime = calm ? 1 : 0;
    kick(Joint.sq, more ? -0.9 : 0.9);
    kick(Joint.eF, more ? -3 : 3);
    calm ? _snap() : notifyListeners();
  }

  /// Turns the wheel under his paws by so many notches.
  void turn(double notches) {
    _turned += notches;
    calm ? _snap() : notifyListeners();
  }

  static const Pose _cheering = {
    Joint.nx: -64, Joint.ny: -214, Joint.fx: 96, Joint.fy: -216, //
    Joint.nb: -1, Joint.fb: 1, Joint.no: 1, Joint.fo: 1, Joint.eF: 1,
    Joint.low: 0.5, Joint.mo: 0.75, Joint.sm: 1, Joint.head: -8,
    Joint.sn: -8, Joint.tail: 1, Joint.wag: 1, Joint.lid: 0.9,
    // Whatever he was doing, he puts it down and stands up.
    Joint.hold: 0, Joint.sit: 0,
  };

  static const Pose _proud = {
    Joint.joy: 1, Joint.sm: 1, Joint.smirk: 0.3, Joint.head: -9, //
    Joint.sn: -9, Joint.lean: -5, Joint.sq: 1.06, Joint.nx: -8, Joint.ny: -58,
    Joint.fx: 60, Joint.fy: -60, Joint.eF: 0.85, Joint.brow: 0.5,
    Joint.tail: 0.8, Joint.wag: 1, Joint.hold: 0, Joint.sit: 0,
  };

  static const Pose _surprised = {
    Joint.lid: 1, Joint.pupil: -0.5, Joint.brow: 1, Joint.oh: 1, //
    Joint.px: 0.1, Joint.py: 0, Joint.eN: 1.1, Joint.eF: 1.05,
    Joint.nx: -74, Joint.ny: -138, Joint.nb: -1, Joint.fx: 104, //
    Joint.fy: -140,
    Joint.fb: 1,
    Joint.no: 1,
    Joint.fo: 1,
    Joint.sq: 1.05,
    Joint.lean: -4,
    Joint.hold: 0,
  };

  static const Pose _teasing = {
    Joint.wink: 1,
    Joint.smirk: 1,
    Joint.tongue: 1,
    Joint.mo: 0.42,
    Joint.lid: 1, //
    Joint.brow: 0.5, Joint.pupil: 0.15, Joint.px: 0, Joint.py: 0,
    Joint.head: 7, Joint.lean: 3, Joint.eF: 0.7, Joint.wag: 1,
  };

  static const Pose _sleepy = {
    Joint.lid: 0.34, Joint.brow: 0.35, Joint.sm: 0.2, Joint.head: 7, //
    Joint.sn: 9, Joint.px: 0.2, Joint.py: 0.9, Joint.eN: 0.72, Joint.eF: 0.02,
    Joint.sq: 0.97, Joint.ny: -56, Joint.fy: -58,
  };

  static const Pose _surprisedAwake = {
    Joint.lid: 1, Joint.brow: 1, Joint.pupil: -0.3, Joint.head: -3, //
    Joint.eN: 1.05, Joint.eF: 0.9, Joint.sm: 0.1, Joint.px: 0.2, Joint.py: 0,
  };

  /// He is heard in the same tap as the answer, also when he is off.
  static const _sounds = {
    PetAct.drink: Sound.water,
    PetAct.eat: Sound.food,
    PetAct.gym: Sound.lift,
    PetAct.lift: Sound.lift,
    PetAct.cheer: Sound.done,
    PetAct.proud: Sound.done,
    PetAct.surprise: Sound.record,
    PetAct.poke: Sound.chirp,
    PetAct.wave: Sound.chirp,
  };

  /// Does something once and then goes back to what he was doing. Completes
  /// when he has finished, or when something else interrupts him.
  Future<void> act(PetAct what, {String? item}) {
    if (what == PetAct.lift && mode != PetMode.full) what = PetAct.cheer;
    if (_sounds[what] case final sound?) Sounds.play(sound);
    if (instead != null) {
      if (item != null) thing = item;
      thingTime = 0;
      thingTilt = switch (what) {
        PetAct.drink => 24,
        PetAct.eat => -7,
        _ => 0,
      };
    }
    return _play(switch (what) {
      PetAct.drink => _drink(item ?? 'glass'),
      PetAct.eat => _eat(item ?? 'dates'),
      PetAct.gym => _gym(),
      PetAct.stretch => _stretch(),
      PetAct.hop => [
        (
          0,
          const {Joint.sq: 0.82, Joint.nx: 20, Joint.ny: -60, Joint.lid: 0.8},
          null,
        ),
        (
          130,
          const {
            Joint.air: 1, Joint.sq: 1.08, Joint.nx: -30, Joint.ny: -130, //
            Joint.fx: 86, Joint.fy: -150, Joint.eF: 1, Joint.sm: 1,
            Joint.lid: 1, Joint.no: 1, Joint.fo: 1,
          },
          () => kick(Joint.y, -620),
        ),
        (460, const {Joint.sq: 0.9}, null),
        (640, const {}, null),
      ],
      PetAct.cheer => [
        (0, const {Joint.sq: 0.84}, null),
        (120, _cheering, () => kick(Joint.y, -420)),
        (620, {..._cheering, Joint.sq: 0.94, Joint.joy: 1}, null),
        (740, {..._cheering, Joint.joy: 1}, () => kick(Joint.y, -300)),
        (1500, const {}, null),
      ],
      PetAct.yawn => _yawn(),
      PetAct.nod => [
        for (final (ms, head) in const [(0, 12.0), (170, -3.0), (330, 10.0)])
          (
            ms,
            {
              Joint.head: head, Joint.sn: max(0.0, head), Joint.sm: 1, //
              if (head > 0) Joint.lid: 0.5,
            },
            null,
          ),
        (520, const {}, null),
      ],
      PetAct.poke => _poke(),
      PetAct.proud => [
        (0, const {Joint.sq: 0.9, Joint.lid: 0.5}, null),
        (150, _proud, () => kick(Joint.eF, 5)),
        (900, {..._proud, Joint.head: -12, Joint.sq: 1.08}, null),
        (1150, _proud, null),
        (1700, const {}, null),
      ],
      PetAct.surprise => [
        (0, const {Joint.sq: 0.86, Joint.lid: 1}, null),
        (90, _surprised, () => kick(Joint.y, -260)),
        (1000, const {Joint.lid: 1, Joint.sm: 0.9, Joint.brow: 0.6}, null),
        (1400, const {}, null),
      ],
      PetAct.tease => [
        (0, const {Joint.lid: 1, Joint.smirk: 0.6, Joint.brow: 0.6}, null),
        (180, _teasing, () => kick(Joint.eF, 4)),
        (1200, const {Joint.smirk: 0.5}, null),
        (1400, const {}, null),
      ],
      PetAct.doze => [
        (0, _sleepy, null),
        (
          700,
          {..._sleepy, Joint.lid: 0.12, Joint.head: 15, Joint.sn: 16},
          null,
        ),
        (1500, _surprisedAwake, () => kick(Joint.eF, 7)),
        (1950, _sleepy, null),
        (2700, const {}, null),
      ],
      PetAct.lift => const [
        (
          0,
          {
            Joint.sq: 0.72, Joint.ny: -108, Joint.fy: -108, Joint.lid: 0.45, //
            Joint.lt: 14, Joint.sm: -0.7, Joint.head: 4,
          },
          null,
        ),
        (330, {Joint.sq: 1.03, Joint.sm: 0.4, Joint.lid: 0.8}, null),
        (640, {}, null),
      ],
      PetAct.wave => [
        for (var i = 0; i < 5; i++)
          (
            i * 210,
            {
              Joint.nx: i.isEven ? -58 : -84, Joint.ny: i.isEven ? -206 : -192,
              Joint.no: 1, Joint.nb: -1, Joint.sm: 1, Joint.lid: 0.9, //
              Joint.px: 0.2, Joint.eF: 0.8, Joint.head: 3, Joint.wag: 1,
            },
            null,
          ),
        (1060, const {}, null),
      ],
    });
  }

  List<Frame> _drink(String vessel) {
    item = (vessel, 0.8);
    final m = mouth(snout: -20, head: -10);
    final up = {
      Joint.hold: 1.0, Joint.nx: m.dx - 4, Joint.ny: m.dy + 30, //
      Joint.fx: m.dx + 30, Joint.fy: m.dy + 22, Joint.sn: -20.0,
      Joint.head: -10.0, Joint.hr: -62.0, Joint.lid: 0.12, Joint.low: 0.3,
      Joint.eF: 1.0, Joint.sm: 1.0,
    };
    void gulp() {
      kick(Joint.sq, -1.1);
      kick(Joint.eF, 3);
    }

    return [
      (
        0,
        {
          Joint.hold: 1, Joint.nx: m.dx - 24, Joint.ny: m.dy + 52, //
          Joint.fx: m.dx + 14, Joint.fy: m.dy + 50, Joint.lid: 0.95,
          Joint.px: 0.9, Joint.py: 0.5,
        },
        null,
      ),
      (170, up, gulp),
      (450, up, gulp),
      (730, up, gulp),
      (
        1000,
        const {
          Joint.hold: 0, Joint.mo: 0.7, Joint.lid: 0.9, Joint.sq: 1.04, //
          Joint.sn: -4, Joint.eF: 1, Joint.nx: 40, Joint.ny: -84,
          Joint.fx: 70, Joint.fy: -86,
        },
        () => kick(Joint.y, -90),
      ),
      (1500, const {Joint.sm: 1}, null),
      (1700, const {}, null),
    ];
  }

  List<Frame> _eat(String food) {
    item = (food, 0.66);
    final m = mouth(snout: 14, head: 6);
    final bite = {
      Joint.hold: 1.0, Joint.nx: m.dx - 34, Joint.ny: m.dy + 44, //
      Joint.fx: m.dx + 24, Joint.fy: m.dy + 44, Joint.sn: 22.0,
      Joint.head: 9.0, Joint.lid: 0.5, Joint.px: 0.7, Joint.py: 0.9,
    };
    final chew = {
      ...bite, Joint.sn: 2.0, Joint.head: 0.0, Joint.mo: 0.5, //
      Joint.hold: 0.92, Joint.eF: 0.6,
    };
    return [
      (0, {...bite, Joint.sn: 4, Joint.head: 0, Joint.lid: 1}, null),
      (190, bite, null),
      (380, chew, null),
      (540, {...bite, Joint.hold: 0.84}, null),
      (740, {...chew, Joint.hold: 0.8}, null),
      (900, {...bite, Joint.hold: 0.7}, null),
      (
        1080,
        const {
          Joint.hold: 0, Joint.sm: 1, Joint.joy: 1, Joint.brow: 0.4, //
          Joint.nx: 24, Joint.ny: -52, Joint.fx: 54, Joint.fy: -56,
          Joint.sq: 0.95, Joint.eF: 0.8,
        },
        () => kick(Joint.sq, 2),
      ),
      (1800, const {}, null),
    ];
  }

  List<Frame> _gym() {
    item = ('dumbbell', 0.95);
    const low = {
      Joint.hold: 1.0, Joint.nx: 30.0, Joint.ny: -104.0, Joint.fx: 86.0, //
      Joint.fy: -104.0, Joint.sq: 0.94, Joint.lid: 0.55, Joint.lt: 12.0,
      Joint.sm: -0.5,
    };
    final high = {
      ...low, Joint.nx: 2.0, Joint.ny: -236.0, Joint.fx: 60.0, //
      Joint.fy: -236.0, Joint.sq: 1.06, Joint.lid: 0.7, Joint.nb: -1.0,
      Joint.head: -4.0,
    };
    return [
      (0, {...low, Joint.ny: -92, Joint.fy: -92}, null),
      (220, high, null),
      (560, low, null),
      (820, high, null),
      (
        1260,
        {
          ...low, Joint.ny: -60, Joint.fy: -60, Joint.hold: 0, Joint.sm: 1, //
          Joint.lt: 0,
        },
        null,
      ),
      (1560, const {}, null),
    ];
  }

  List<Frame> _stretch() {
    const wide = {
      Joint.mo: 0.8, Joint.lid: 0.03, Joint.nx: -52.0, Joint.ny: -222.0, //
      Joint.fx: 88.0, Joint.fy: -226.0, Joint.nb: -1.0, Joint.no: 1.0,
      Joint.fo: 1.0, Joint.sq: 1.12, Joint.lean: -6.0, Joint.head: -10.0,
      Joint.eN: 0.6, Joint.eF: 0.1, Joint.tail: 1.0,
    };
    return const [
      (0, {Joint.sq: 0.9, Joint.lid: 0.3}, null),
      (200, wide, null),
      (1150, {Joint.lid: 0.9, Joint.sm: 1, Joint.sq: 0.96}, null),
      (1600, {}, null),
    ];
  }

  List<Frame> _yawn() {
    const wide = {
      Joint.mo: 0.85, Joint.lid: 0.04, Joint.head: -14.0, Joint.sn: -12.0, //
      Joint.eN: 0.35, Joint.eF: 0.0, Joint.sq: 1.05,
    };
    return [
      (0, {...wide, Joint.mo: 0.3, Joint.lid: 0.4}, null),
      (220, wide, null),
      (1050, _sleepy, null),
      (1700, const {}, null),
    ];
  }

  List<Frame> _poke() {
    kick(Joint.eN, -6);
    kick(Joint.tail, 9);
    return [
      (
        0,
        const {
          Joint.sq: 0.9, Joint.lid: 1, Joint.brow: 1, Joint.oh: 0.6, //
          Joint.pupil: -0.4, Joint.px: 0, Joint.py: 0,
        },
        null,
      ),
      // He takes it one way or the other, so that a second poke is worth it.
      (
        240,
        _random.nextBool()
            ? _teasing
            : const {
                Joint.sq: 1.04, Joint.joy: 1, Joint.sm: 1, Joint.mo: 0.45, //
                Joint.eF: 0.9, Joint.brow: 0.5, Joint.head: -5,
              },
        null,
      ),
      (1150, const {}, null),
    ];
  }

  /// A nudge that springs back.
  void kick(Joint j, double by) {
    if (!calm) _speed[j] = _speed[j]! + by;
  }

  /// Holds a change on top of his pose. Empty lets go.
  void hold(Pose pose) {
    if (_done != null) return;
    _over = pose;
    if (calm) _snap();
  }

  /// Follows a spot in the scene with his eyes. Null looks around again.
  void look(Offset? at) {
    if (at == null) {
      _gaze = null;
    } else {
      final p = placed;
      final q =
          Offset((at.dx - p.x) / (flip ? -p.scale : p.scale), 0) +
          Offset(0, (at.dy - y) / p.scale);
      _gaze = Offset(
        ((q.dx - 20) / 120).clamp(-1, 1),
        ((q.dy + 185) / 120).clamp(-1, 1),
      );
    }
    if (calm) _snap();
  }

  /// Where his mouth is for these angles, in his own coordinates.
  Offset mouth({double? snout, double? head}) {
    final a = ((snout ?? this[Joint.sn]) + 6) * pi / 180;
    final h = (head ?? this[Joint.head]) * pi / 180;
    final p = Offset(10 + cos(a) * 84, -24 + sin(a) * 84);
    return Offset(
      p.dx * cos(h) - p.dy * sin(h),
      -140 + p.dx * sin(h) + p.dy * cos(h),
    );
  }

  /// His mouth, or where the object stands, in the scene.
  Offset get spot {
    if (!here) return Offset(x, y - 110 * scale);
    final p = placed;
    final m = mouth() + const Offset(14, 20);
    return Offset(p.x + m.dx * p.scale * (flip ? -1 : 1), y + m.dy * p.scale);
  }

  // ── Time ──

  Future<void> _play(List<Frame> frames) {
    _finish();
    final done = _done = Completer<void>();
    _frames = frames;
    _next = 0;
    _played = 0;
    if (calm) {
      // One still frame of what he does, and then back.
      _over = frames[min(frames.length - 1, frames.length ~/ 2)].$2;
      _snap();
    } else {
      _runFrames();
    }
    notifyListeners();
    return done.future;
  }

  void _runFrames() {
    while (_next < _frames.length && _frames[_next].$1 <= _played) {
      final (_, pose, also) = _frames[_next++];
      _over = pose;
      also?.call();
    }
    if (_next == _frames.length) _finish();
  }

  void _finish() {
    final done = _done;
    if (done == null) return;
    _done = null;
    _over = const {};
    if (calm) _snap();
    done.complete();
  }

  Pose get _target => {
    ...rest,
    if (_gaze == null && _done == null) ...{
      Joint.px: _looking.$1,
      Joint.py: _looking.$2,
    },
    ..._pose(calm ? 0 : time),
    ..._over,
    if (_gaze case final g?) ...{
      Joint.px: g.dx,
      Joint.py: g.dy,
      if (_done == null) ...{
        Joint.head: (g.dy * 7).clamp(-8, 9),
        Joint.sn: g.dy * 14,
        Joint.lid: 0.95,
      },
    },
  };

  void _snap() {
    _now.addAll(_target);
    notifyListeners();
  }

  /// Moves everything on by [dt] seconds.
  void step(double dt) {
    if (_done != null) {
      _played += dt * 1000;
      if (!calm) {
        _runFrames();
      } else if (_played >= 900) {
        _finish();
      }
    }
    if (thingTime < 1) {
      thingTime = min(1, thingTime + dt / 0.62);
      if (thingTime == 1) thing = instead;
    }
    if (plateTime < 1) plateTime = min(1, plateTime + dt / 0.26);
    if (calm) {
      notifyListeners();
      return;
    }
    time += dt;
    _blink -= dt;
    _glance -= dt;
    if (_blink < 0) _blink = 2 + _random.nextDouble() * 3.5;
    if (_glance < 0) {
      _glance = 1.6 + _random.nextDouble() * 3;
      _looking = (
        _random.nextDouble() * 1.5 - 0.5,
        _random.nextDouble() * 1.1 - 0.3,
      );
    }
    final target = _target;
    final h = dt / 2;
    for (var i = 0; i < 2; i++) {
      for (final j in Joint.values) {
        final (k, c) = _springs[j] ?? (170, 20);
        _speed[j] =
            _speed[j]! + ((target[j]! - _now[j]!) * k - _speed[j]! * c) * h;
        _now[j] = _now[j]! + _speed[j]! * h;
      }
    }
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_gone) super.notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    final done = _done;
    _done = null;
    done?.complete();
    super.dispose();
  }
}
