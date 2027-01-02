import 'package:flutter/material.dart';
import 'app_theme.dart';

/// One subject's flat colours. Depth comes from the darker tones, never from a
/// gradient or a border. The pet's tones shift a little in each world.
class World {
  final Color field, deep, deeper, light, ink, shadow;
  final Color pet, petShade, petDark, petDarkest, petLight;

  const World._({
    required this.field,
    required this.deep,
    required this.deeper,
    required this.light,
    required this.ink,
    required this.shadow,
    this.pet = const Color(0xFFCDFF00),
    this.petShade = const Color(0xFFA3D100),
    this.petDark = const Color(0xFF769A00),
    this.petDarkest = const Color(0xFF597600),
    this.petLight = const Color(0xFFEEFFAE),
  });

  static const water = World._(
    field: Color(0xFF4FBBFF),
    deep: Color(0xFF3299E0),
    deeper: Color(0xFF1F6FA8),
    light: Color(0xFF8FD5FF),
    ink: Color(0xFF04273F),
    shadow: Color(0x4204273F),
  );
  static const food = World._(
    field: Color(0xFFFF8A4C),
    deep: Color(0xFFE66C2D),
    deeper: Color(0xFFAE4818),
    light: Color(0xFFFFB488),
    ink: Color(0xFF431500),
    shadow: Color(0x42431500),
  );
  static const move = World._(
    field: Color(0xFFFF9DBE),
    deep: Color(0xFFEA7CA3),
    deeper: Color(0xFFA9476F),
    light: Color(0xFFFFC4D8),
    ink: Color(0xFF4C0D2A),
    shadow: Color(0x3D4C0D2A),
  );

  /// The same with a saffron pet: the one of a coach, who comes by.
  static const visitor = World._(
    field: Color(0xFFFF9DBE),
    deep: Color(0xFFEA7CA3),
    deeper: Color(0xFFA9476F),
    light: Color(0xFFFFC4D8),
    ink: Color(0xFF4C0D2A),
    shadow: Color(0x3D4C0D2A),
    pet: Color(0xFFFF8A4C),
    petShade: Color(0xFFDE6429),
    petDark: Color(0xFFB04A17),
    petDarkest: Color(0xFF8A3510),
    petLight: Color(0xFFFFE0C2),
  );

  /// Reading, sleep, weight and habits.
  static const calm = World._(
    field: Color(0xFFFBE6B0),
    deep: Color(0xFFEBCB82),
    deeper: Color(0xFFB18D42),
    light: Color(0xFFFFF4D3),
    ink: Color(0xFF33260A),
    shadow: Color(0x3833260A),
    pet: Color(0xFFBCEB00),
    petShade: Color(0xFF8FB800),
    petDark: Color(0xFF688800),
    petDarkest: Color(0xFF4E6700),
    petLight: Color(0xFFE6FAA0),
  );
  static const done = World._(
    field: Color(0xFFCDFF00),
    deep: Color(0xFFA8D900),
    deeper: Color(0xFF5F7F00),
    light: Color(0xFFE6FF80),
    ink: Color(0xFF1B2A05),
    shadow: Color(0x4D1B2A05),
    pet: Color(0xFFEBFF9E),
    petShade: Color(0xFF7FA600),
    petDark: Color(0xFF587600),
    petDarkest: Color(0xFF415800),
    petLight: Color(0xFFFFFFEA),
  );

  /// Evenings and fasting.
  static const wine = World._(
    field: Color(0xFF4C0D2A),
    deep: Color(0xFF380720),
    deeper: Color(0xFF7B2A4C),
    light: Color(0xFF6A1C3E),
    ink: Color(0xFFFFC4D8),
    shadow: Color(0x57000000),
    petShade: Color(0xFF9CC800),
    petDark: Color(0xFF6B8C00),
    petDarkest: Color(0xFF4F6900),
  );

  /// Lists, sheets and everything without a subject.
  static const night = World._(
    field: Color(0xFF10120C),
    deep: Color(0xFF1E2118),
    deeper: Color(0xFF2F3326),
    light: Color(0xFF454B37),
    ink: Color(0xFFF7F8EE),
    shadow: Color(0x80000000),
    petShade: Color(0xFF9CC800),
    petDark: Color(0xFF6B8C00),
    petDarkest: Color(0xFF4F6900),
  );

  /// The lower half of food screens.
  static const kitchen = World._(
    field: Color(0xFF431500),
    deep: Color(0xFF642408),
    deeper: Color(0xFF8A3A12),
    light: Color(0xFF8A3A12),
    ink: Color(0xFFFFE9DA),
    shadow: Color(0x4D000000),
    petShade: Color(0xFF9CC800),
    petDark: Color(0xFF6B8C00),
    petDarkest: Color(0xFF4F6900),
  );

  /// The same on a day that is fasted.
  static const cellar = World._(
    field: Color(0xFF26030F),
    deep: Color(0xFF45102A),
    deeper: Color(0xFF6A1C3E),
    light: Color(0xFF6A1C3E),
    ink: Color(0xFFFFD9E6),
    shadow: Color(0x4D000000),
    petShade: Color(0xFF9CC800),
    petDark: Color(0xFF6B8C00),
    petDarkest: Color(0xFF4F6900),
  );

  bool get isDark => ink.computeLuminance() > 0.4;

  /// What rows and quiet buttons are made of.
  Color get raised => this == night ? AppColors.surface : deep;

  /// Text that matters less.
  Color get quiet =>
      this == night ? AppColors.textSecondary : ink.withValues(alpha: 0.78);

  static World of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WorldScope>()?.world ?? night;
}

/// Puts [child] in a world: its ink for text and icons, and its field behind
/// it unless [paint] is off.
class InWorld extends StatelessWidget {
  final World world;
  final bool paint;
  final Widget child;

  const InWorld(
    this.world, {
    super.key,
    this.paint = true,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final inside = _WorldScope(
      world: world,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: world.ink),
        child: child,
      ),
    );
    return paint ? ColoredBox(color: world.field, child: inside) : inside;
  }
}

class _WorldScope extends InheritedWidget {
  final World world;

  const _WorldScope({required this.world, required super.child});

  @override
  bool updateShouldNotify(_WorldScope old) => old.world != world;
}
