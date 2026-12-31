import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import 'assessment_tab.dart';
import 'measurements_tab.dart';
import 'nutrition_tab.dart';
import 'steps_tab.dart';
import 'week_list_screen.dart' show weekRange;
import 'weight_tab.dart';

class WeekDetailScreen extends StatefulWidget {
  final FitnessWeek week;

  const WeekDetailScreen({super.key, required this.week});

  @override
  State<WeekDetailScreen> createState() => _WeekDetailScreenState();
}

class _WeekDetailScreenState extends State<WeekDetailScreen> {
  // The forms fill themselves in once, so wait for what is already saved.
  late final Future<void> _loaded = Future.microtask(
    () => mounted
        ? context.read<FitnessProvider>().loadWeekDetails(widget.week.id)
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(weekRange(widget.week)),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l.food),
              Tab(text: l.weight),
              Tab(text: l.steps),
              Tab(text: l.assessment),
              Tab(text: l.measurements),
            ],
          ),
        ),
        body: FutureBuilder(
          future: _loaded,
          builder: (context, snapshot) =>
              snapshot.connectionState != ConnectionState.done
              ? const SizedBox.shrink()
              : TabBarView(
                  children: [
                    NutritionTab(week: widget.week),
                    WeightTab(week: widget.week),
                    StepsTab(week: widget.week),
                    AssessmentTab(week: widget.week),
                    MeasurementsTab(week: widget.week),
                  ],
                ),
        ),
      ),
    );
  }
}
