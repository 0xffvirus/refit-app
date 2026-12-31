import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Progress photos on disk. The database keeps only the file name, because
/// iOS can move the app's documents folder when the app updates.
class PhotoStore {
  static Future<Directory> directory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'body_photos')).create(recursive: true);
  }

  /// [stored] is a file name, or a full path saved by an older version.
  static File resolve(Directory directory, String stored) =>
      File(p.join(directory.path, p.basename(stored)));
}
