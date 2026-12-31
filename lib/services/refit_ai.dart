import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/food_entry.dart';
import 'plus_service.dart';

enum AiProblem {
  /// This month's uses are gone.
  limit,

  /// Today's free uses are gone for everyone.
  busy,
  failed,
}

class AiException implements Exception {
  final AiProblem problem;
  const AiException(this.problem);
}

/// Talks to the `refit-ai` server function, which checks the subscription and
/// asks Claude. See supabase/functions/refit-ai.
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

  Future<String> summarizeWeek(
    Map<String, String> numbers, {
    required bool arabic,
  }) async {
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
