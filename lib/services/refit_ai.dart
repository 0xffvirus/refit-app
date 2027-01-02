import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/food_entry.dart';
import '../models/program.dart';
import '../utils/program_import.dart';
import '../utils/units.dart';
import 'plus_service.dart';
import 'usage.dart';

enum AiProblem {
  /// This month's free uses are gone, or today's with Plus.
  limit,

  /// Today's free uses are gone for everyone.
  busy,
  failed,
}

class AiException implements Exception {
  final AiProblem problem;
  const AiException(this.problem);
}

enum SaidKind { water, food, habit, set, weight, steps, sleep, mood }

/// One thing that was done, out of a sentence. The server has checked its
/// numbers; see `cleanTold` there.
class Said {
  final SaidKind kind;

  /// The words of the sentence that said it.
  final String quote;

  /// ml, kcal, the unit of the habit, kg, steps, hours, or 1 to 5.
  final double amount;

  /// A habit or an exercise as it was sent, or what was eaten.
  final String which;
  final int reps, sets;
  final double protein, carbs, fat;

  const Said(
    this.kind, {
    this.quote = '',
    required this.amount,
    this.which = '',
    this.reps = 0,
    this.sets = 1,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  factory Said.fromJson(Map<String, dynamic> json) {
    double number(String key) => (json[key] as num).toDouble();
    return Said(
      SaidKind.values.byName(json['kind'] as String),
      quote: json['quote'] as String,
      amount: number('amount'),
      which: json['which'] as String,
      reps: number('reps').round(),
      sets: number('sets').round(),
      protein: number('protein'),
      carbs: number('carbs'),
      fat: number('fat'),
    );
  }
}

/// A short answer to choose, and the sentence it stands for.
typedef Reply = ({String label, String say});

/// What a sentence came to.
class Told {
  final List<Said> items;

  /// Something that has to be known first.
  final ({String text, List<Reply> options})? question;

  /// `day` or `week` when they asked how it is going, or `none`.
  final String answer;

  /// The words nothing was made of.
  final String missed;

  const Told({
    this.items = const [],
    this.question,
    this.answer = 'none',
    this.missed = '',
  });

  factory Told.fromJson(Map<String, dynamic> json) => Told(
    items: [
      for (final item in json['items'] as List)
        Said.fromJson(item as Map<String, dynamic>),
    ],
    question: switch (json['question']) {
      {'text': final String text, 'options': final List<dynamic> options} => (
        text: text,
        options: [
          for (final o in options)
            (label: o['label'] as String, say: o['say'] as String),
        ],
      ),
      _ => null,
    },
    answer: json['answer'] as String,
    missed: json['missed'] as String,
  );
}

/// Talks to the `refit-ai` server function, which checks the subscription and
/// asks the AI. See supabase/functions/refit-ai.
class RefitAi {
  RefitAi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> _ask(Map<String, Object?> body) async {
    try {
      final plus = PlusService.instance;
      final response = await _client
          .post(
            plus.aiEndpoint,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'user': await plus.userId, ...body}),
          )
          .timeout(const Duration(seconds: 90));
      final answer =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode == 200) return answer;
      throw AiException(switch (answer['error']) {
        'limit' => AiProblem.limit,
        'busy' => AiProblem.busy,
        _ => AiProblem.failed,
      });
    } on AiException {
      rethrow;
    } catch (_) {
      throw const AiException(AiProblem.failed);
    }
  }

  /// Null when there is no food in [text] or in the PNG [photo].
  Future<Food?> estimateMeal({
    required String text,
    Uint8List? photo,
    required bool arabic,
  }) async {
    unawaited(Usage.instance.count(Used.meal));
    final answer = await _ask({
      'kind': 'meal',
      'language': arabic ? 'ar' : 'en',
      'text': text,
      if (photo != null) 'image': base64Encode(photo),
    });
    if (answer case {
      'found': final bool found,
      'name': final String name,
      'calories': final num calories,
      'protein': final num protein,
      'carbs': final num carbs,
      'fat': final num fat,
    }) {
      if (!found) return null;
      return Food(
        name: name,
        calories: calories.toDouble(),
        protein: protein.toDouble(),
        carbs: carbs.toDouble(),
        fat: fat.toDouble(),
      );
    }
    throw const AiException(AiProblem.failed);
  }

  /// What [text] says was done, out of these [habits] and [exercises].
  Future<Told> understand(
    String text, {
    required List<String> habits,
    required List<String> exercises,
    required bool arabic,
  }) async {
    unawaited(Usage.instance.count(Used.tell));
    final answer = await _ask({
      'kind': 'tell',
      'language': arabic ? 'ar' : 'en',
      'text': text,
      'habits': habits,
      'exercises': exercises,
      'pounds': usUnits,
    });
    try {
      return Told.fromJson(answer);
    } catch (_) {
      throw const AiException(AiProblem.failed);
    }
  }

  /// The program in the PNG [pictures], or null when there is none.
  Future<Program?> readProgram(
    List<Uint8List> pictures, {
    required bool arabic,
  }) async {
    final answer = await _ask({
      'kind': 'program',
      'language': arabic ? 'ar' : 'en',
      'images': [for (final p in pictures) base64Encode(p)],
    });
    int? known(Object? n, [int least = 1]) =>
        (n as num) < least ? null : n.round();
    try {
      final days = <BroughtDay>[
        for (final day in answer['days'] as List)
          (
            title: day['name'] as String,
            weekday: (day['weekday'] as num?)?.round(),
            items: [
              for (final e in day['exercises'] as List)
                itemNamed(
                  e['name'] as String,
                  sets: known(e['sets']),
                  reps: known(e['reps']),
                  seconds: known(e['seconds']),
                  rest: known(e['rest'], 0),
                  linked: e['superset'] as bool,
                ),
            ],
          ),
      ];
      return days.isEmpty
          ? null
          : programOfDays(answer['name'] as String, days);
    } catch (_) {
      throw const AiException(AiProblem.failed);
    }
  }

  Future<String> summarizeWeek(
    Map<String, String> numbers, {
    required bool arabic,
  }) async {
    unawaited(Usage.instance.count(Used.letter));
    final answer = await _ask({
      'kind': 'week',
      'language': arabic ? 'ar' : 'en',
      'numbers': numbers,
    });
    if (answer case {
      'summary': final String summary,
    } when summary.trim().isNotEmpty) {
      return summary.trim();
    }
    throw const AiException(AiProblem.failed);
  }
}
