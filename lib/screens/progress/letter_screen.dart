import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
import '../../utils/world.dart';
import '../../widgets/marked_text.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import '../plus/ai_consent.dart';
import '../plus/plus_screen.dart';
import '../recipes/recipe_bits.dart';

/// The week as a letter, which he writes from the numbers of that week.
class LetterScreen extends StatefulWidget {
  /// What is sent: the name of a number, and the number as it is shown.
  final Map<String, String> numbers;

  /// The colour of each number in the text.
  final Map<String, World> worlds;

  /// Written before.
  final String? letter;
  final ValueChanged<String> onWritten;
  final RefitAi? ai;

  const LetterScreen({
    super.key,
    required this.numbers,
    required this.worlds,
    this.letter,
    required this.onWritten,
    this.ai,
  });

  @override
  State<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends State<LetterScreen> {
  static const _ground = 200.0;

  final _pet = Pet(
    x: 0,
    y: _ground - 16,
    scale: 0.72,
    flip: true,
    shadow: false,
    instead: 'pen',
  );
  late String? _letter = widget.letter;
  AiProblem? _problem;
  bool _writing = false;

  /// Whether the letter was written while this was open.
  bool _helped = false;

  @override
  void initState() {
    super.initState();
    _pet.be(Habitually.sit);
    if (_letter == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _write());
    }
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  Future<void> _write() async {
    if (!mounted) return;
    final arabic = AppLocalizations.of(context).isArabic;
    final done = widget.onWritten;
    _pet.be(Habitually.write);
    setState(() {
      _writing = true;
      _problem = null;
    });
    try {
      final letter = await (widget.ai ?? RefitAi()).summarizeWeek(
        widget.numbers,
        arabic: arabic,
      );
      // It counts as a use, so it is kept even when this was closed.
      done(letter);
      _helped = true;
      if (mounted) setState(() => _letter = letter);
    } on AiException catch (e) {
      if (mounted) setState(() => _problem = e.problem);
    } finally {
      if (mounted) {
        _pet.be(Habitually.sit);
        setState(() => _writing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const world = World.calm;
    final plus = _problem == AiProblem.limit && !PlusService.instance.isActive;
    return PopScope(
      onPopInvokedWithResult: (closed, _) {
        if (closed && _helped) offerPlus(Navigator.of(context).context);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: world.field,
          body: InWorld(
            world,
            child: Stack(
              children: [
                // The ground goes on when the page is pulled up.
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  height: 120,
                  child: ColoredBox(color: world.deep),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: TopIcon(
                            'back',
                            MaterialLocalizations.of(context).backButtonTooltip,
                            () => Navigator.pop(context),
                          ),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: box.maxHeight,
                              ),
                              child: ColoredBox(
                                color: world.field,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: _paper(l),
                                    ),
                                    _signature(l, box.maxWidth),
                                    ColoredBox(
                                      color: world.deep,
                                      child: Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          20,
                                          0,
                                          20,
                                          24 +
                                              MediaQuery.paddingOf(
                                                context,
                                              ).bottom,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              l.letterNote,
                                              style: const TextStyle(
                                                fontSize: 17,
                                                height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            BigButton(
                                              _writing
                                                  ? l.writing
                                                  : plus
                                                  ? l.plus
                                                  : _letter == null
                                                  ? l.tryAgain
                                                  : l.writeAgain,
                                              onPressed: _writing
                                                  ? null
                                                  : plus
                                                  ? () => open(
                                                      context,
                                                      const PlusScreen(),
                                                    )
                                                  : _write,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paper(AppLocalizations l) => Container(
    constraints: const BoxConstraints(minHeight: 300),
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
    decoration: const BoxDecoration(
      color: Color(0xFFFFFDF6),
      borderRadius: BorderRadiusDirectional.only(
        topStart: Radius.circular(12),
        topEnd: Radius.circular(40),
        bottomStart: Radius.circular(12),
        bottomEnd: Radius.circular(12),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.weekInWords,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
            style: TextStyle(
              fontSize: 42,
              height: l.isArabic ? 1.3 : 1.05,
              letterSpacing: l.isArabic ? 0 : -1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_writing || _problem != null)
                Text(
                  _writing ? l.writing : aiProblemText(l, _problem!),
                  style: const TextStyle(fontSize: 21, height: 1.5),
                )
              else
                for (final (i, text) in _paragraphs.indexed) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _Coming(i, child: _coloured(l, text)),
                ],
            ],
          ),
        ),
      ],
    ),
  );

  Iterable<String> get _paragraphs => (_letter ?? '')
      .split(RegExp(r'\n+'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty);

  /// The numbers stand out in the colour of what they count.
  Widget _coloured(AppLocalizations l, String text) {
    final numbers = widget.worlds.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    // Not in the middle of a longer number.
    final any = RegExp(
      '(?<![\\d.,])(?:${numbers.map(RegExp.escape).join('|')})(?!\\d)',
    );
    return MarkedText(
      text,
      style: TextStyle(fontSize: 21, height: l.isArabic ? 1.8 : 1.5),
      marks: [
        if (numbers.isNotEmpty)
          for (final match in any.allMatches(text))
            (
              from: match.start,
              to: match.end,
              fill: widget.worlds[match[0]]!.field,
              ink: widget.worlds[match[0]]!.ink,
              struck: false,
            ),
      ],
    );
  }

  Widget _signature(AppLocalizations l, double width) {
    _pet.x = width - 96;
    return SizedBox(
      height: _ground,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: HabitGround(World.calm, 34, mirror: l.isArabic),
            ),
          ),
          Positioned.fill(child: PetView(_pet)),
          PositionedDirectional(
            start: 22,
            top: 56,
            width: width - 210,
            child: Transform.rotate(
              angle: l.isArabic ? 0.08 : -0.08,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  petName(context),
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 52,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One paragraph after the other.
class _Coming extends StatelessWidget {
  final int index;
  final Widget child;

  const _Coming(this.index, {required this.child});

  @override
  Widget build(BuildContext context) {
    final total = 420 + index * 260;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : total,
      ),
      curve: Interval(index * 260 / total, 1, curve: Curves.easeOutCubic),
      builder: (_, t, child) => Transform.translate(
        offset: Offset(0, 14 * (1 - t)),
        child: Opacity(opacity: t, child: child),
      ),
      child: child,
    );
  }
}
