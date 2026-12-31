import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/water_entry.dart';
import '../../providers/water_provider.dart';
import '../../services/tutorial_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';

const _bottles = [200, 330, 600, 1500];

class WaterTrackingScreen extends StatefulWidget {
  const WaterTrackingScreen({super.key});

  @override
  State<WaterTrackingScreen> createState() => _WaterTrackingScreenState();
}

class _WaterTrackingScreenState extends State<WaterTrackingScreen> {
  final _bottlesKey = GlobalKey();
  final _goalKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => TutorialService.instance.onTabEntered(TabId.water),
    );
  }

  @override
  void dispose() {
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    super.dispose();
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.water) return;
    TutorialService.instance.clearPending(TabId.water);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showCoachMarks(
        context: context,
        targets: waterTargets(
          context: context,
          bottlesKey: _bottlesKey,
          goalKey: _goalKey,
        ),
        onSeen: () => TutorialService.instance.markSeen(TabId.water),
      );
    });
  }

  Future<void> _setGoal() async {
    final l = AppLocalizations.of(context);
    final water = context.read<WaterProvider>();
    final goal = await askNumber(
      context,
      title: l.dailyGoal,
      unit: l.ml,
      initial: water.dailyGoalMl,
      whole: true,
    );
    if (goal != null) await water.setGoal(goal.toInt());
  }

  Future<void> _addCustom() async {
    final l = AppLocalizations.of(context);
    final water = context.read<WaterProvider>();
    final ml = await askNumber(
      context,
      title: l.customAmount,
      unit: l.ml,
      whole: true,
    );
    if (ml != null) await water.addWater(ml.toInt());
  }

  void _remove(WaterEntry entry) {
    final water = context.read<WaterProvider>();
    water.removeEntry(entry.id);
    showMessage(
      context,
      AppLocalizations.of(context).mlAmount(entry.amountMl),
      onUndo: () => water.restoreEntry(entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final water = context.watch<WaterProvider>();
    final left = water.dailyGoalMl - water.totalMl;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.waterTracking),
        actions: [
          IconButton(
            key: _goalKey,
            icon: const Icon(Icons.flag_outlined, size: 22),
            tooltip: l.dailyGoal,
            onPressed: _setGoal,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Panel(
            child: Row(
              children: [
                _Tank(level: water.percentage),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: BigNumber(
                          formatNumber(water.totalMl),
                          l.ml,
                          size: 40,
                        ),
                      ),
                      Text(
                        l.ofTarget(
                          '${formatNumber(water.dailyGoalMl)} ${l.ml}',
                        ),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        left > 0 ? l.mlLeft(formatNumber(left)) : l.goalReached,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            key: _bottlesKey,
            children: [
              for (final (i, ml) in _bottles.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    label: l.addMl(ml),
                    button: true,
                    excludeSemantics: true,
                    onTap: () => water.addWater(ml),
                    child: SoftButton(
                      signed(ml),
                      onPressed: () => water.addWater(ml),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SoftButton(l.customAmount, icon: Icons.add, onPressed: _addCustom),
          SectionLabel(l.todayLog),
          if (water.entries.isEmpty)
            Panel(
              child: Text(
                l.noWaterYet,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            Panel.rows(
              children: [
                for (final entry in water.entries)
                  Dismissible(
                    key: ValueKey(entry.id),
                    direction: DismissDirection.endToStart,
                    background: const DeleteBackground(),
                    onDismissed: (_) => _remove(entry),
                    child: ItemRow(
                      title: l.mlAmount(entry.amountMl),
                      trailing: Text(
                        clockTime(entry.createdAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A glass that fills towards the goal. The surface moves while the level
/// changes and then settles.
class _Tank extends StatelessWidget {
  final double level;

  const _Tank({required this.level});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: level),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => CustomPaint(
        size: const Size(104, 176),
        painter: _TankPainter(value, moving: level - value),
      ),
    ),
  );
}

class _TankPainter extends CustomPainter {
  final double level;

  /// How far the level still has to go, which also sets the wave.
  final double moving;

  _TankPainter(this.level, {required this.moving});

  @override
  void paint(Canvas canvas, Size size) {
    final glass = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    );
    canvas.drawRRect(glass, Paint()..color = AppColors.surfaceLight);
    canvas.save();
    canvas.clipRRect(glass);

    if (level > 0) {
      final top = size.height * (1 - level);
      final height = (moving.abs() * 60).clamp(0.0, 8.0);
      final surface = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 2) {
        surface.lineTo(
          x,
          top + sin(x / size.width * 2 * pi + moving * 30) * height,
        );
      }
      surface
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(surface, Paint()..color = AppColors.water);
    }

    // A mark at each quarter of the goal, like a measuring jug.
    for (final quarter in [0.25, 0.5, 0.75]) {
      final y = size.height * (1 - quarter);
      canvas.drawLine(
        Offset(size.width - (quarter == 0.5 ? 24 : 16), y),
        Offset(size.width, y),
        Paint()
          ..color = level > quarter
              ? AppColors.background.withValues(alpha: 0.5)
              : AppColors.textTertiary
          ..strokeWidth = 1,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TankPainter old) =>
      old.level != level || old.moving != moving;
}
