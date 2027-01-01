import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../models/recipe.dart';
import '../services/database_service.dart';
import '../services/photo_store.dart';

/// Own recipes, the saved ones, and the photos that go with them.
class RecipeProvider extends ChangeNotifier {
  static const _prefix = 'recipe_';

  final _db = DatabaseService();
  List<Recipe> own = const [];
  Set<String> saved = const {};
  Directory? _directory;

  /// A recipe somebody stopped writing. Kept until the app closes.
  Recipe? draft;

  Future<void> load() async {
    final recipes = await _db.fetchRecipes();
    final marked = await _db.fetchSavedRecipes();
    if (recipes.any((r) => r.photos.isNotEmpty)) {
      _directory ??= await PhotoStore.directory();
    }
    own = recipes;
    saved = marked;
    notifyListeners();
  }

  /// Null until the photo folder is known.
  File? photo(String name) => switch (_directory) {
    final directory? => PhotoStore.resolve(directory, name),
    null => null,
  };

  /// Copies a picked picture in and returns the name to keep.
  Future<String> addPhoto(String path) async {
    final directory = _directory ??= await PhotoStore.directory();
    final name = '$_prefix${const Uuid().v4()}.jpg';
    await File(path).copy(PhotoStore.resolve(directory, name).path);
    return name;
  }

  Future<void> save(Recipe recipe) async {
    await _db.saveRecipe(recipe);
    await load();
  }

  /// The photos stay, so this can be undone by [save]. [tidy] clears them.
  Future<void> remove(Recipe recipe) async {
    await _db.deleteRecipe(recipe.id);
    await load();
  }

  Future<void> setSaved(Recipe recipe, bool value) async {
    saved = value ? {...saved, recipe.id} : ({...saved}..remove(recipe.id));
    notifyListeners();
    await _db.setRecipeSaved(recipe.id, value);
  }

  /// Deletes recipe photos no recipe has any more. Only for when the app
  /// starts: nothing can be undone or half written then.
  Future<void> tidy() async {
    final kept = {for (final r in await _db.fetchRecipes()) ...r.photos};
    final directory = await PhotoStore.directory();
    for (final file in directory.listSync().whereType<File>()) {
      final name = p.basename(file.path);
      if (name.startsWith(_prefix) && !kept.contains(name)) {
        await file.delete();
      }
    }
  }
}
