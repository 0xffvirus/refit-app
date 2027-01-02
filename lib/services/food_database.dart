import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_entry.dart';

/// Packaged foods from Open Food Facts. Only the search text or barcode is
/// sent, and only when someone asks for a product.
class FoodDatabase {
  FoodDatabase({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _fields =
      'code,product_name,product_name_ar,brands,serving_quantity,nutriments';

  Future<Map<String, dynamic>?> _get(Uri uri) async {
    final response = await _client
        .get(uri, headers: {'User-Agent': 'FoodDiaryApp/1.0'})
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<List<Food>> search(String query, {required bool arabic}) async {
    final json = await _get(
      Uri.https('search.openfoodfacts.org', '/search', {
        'q': query,
        'page_size': '40',
        'fields': _fields,
      }),
    );
    return [
      for (final hit in (json?['hits'] as List?) ?? const [])
        ?parseProduct(hit, arabic: arabic),
    ];
  }

  /// The product with [barcode], or null if it isn't listed.
  Future<Food?> product(String barcode, {required bool arabic}) async {
    final json = await _get(
      Uri.https(
        'world.openfoodfacts.org',
        '/api/v2/product/${Uri.encodeComponent(barcode)}.json',
        {'fields': _fields},
      ),
    );
    return parseProduct(json?['product'], arabic: arabic);
  }
}

/// Reads a product, whose data is typed in by volunteers. Null when it has no
/// name or no believable calories.
Food? parseProduct(Object? product, {required bool arabic}) {
  if (product is! Map) return null;
  double? number(Object? v) {
    final n = v is num ? v.toDouble() : double.tryParse('$v');
    return n != null && n.isFinite && n >= 0 ? n : null;
  }

  String text(Object? v) => v is String ? v.trim() : '';
  final names = [
    text(product[arabic ? 'product_name_ar' : 'product_name']),
    text(product[arabic ? 'product_name' : 'product_name_ar']),
  ].where((n) => n.isNotEmpty);
  final nutriments = product['nutriments'];
  if (names.isEmpty || nutriments is! Map) return null;
  final calories = number(nutriments['energy-kcal_100g']);
  if (calories == null || calories > 950) return null; // pure fat is 900

  // "xx:Almarai" from search, "Almarai, Other" from the product page.
  final brands = product['brands'];
  final brand = (brands is List ? '${brands.firstOrNull ?? ''}' : text(brands))
      .split(',')
      .first
      .split(':')
      .last
      .trim();
  final serving = number(product['serving_quantity']);
  return Food(
    name:
        brand.isEmpty || names.first.toLowerCase().contains(brand.toLowerCase())
        ? names.first
        : '${names.first} · $brand',
    calories: calories,
    protein: number(nutriments['proteins_100g']) ?? 0,
    carbs: number(nutriments['carbohydrates_100g']) ?? 0,
    fat: number(nutriments['fat_100g']) ?? 0,
    per100g: true,
    servingGrams: serving != null && serving > 0 && serving < 2000
        ? serving
        : null,
  );
}
