import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Хранилище пользовательских фотографий (аватары, фото в папках).
///
/// Изображения копируются в отдельную папку внутри документов приложения,
/// чтобы не зависеть от временных файлов, выданных системным выбором фото.
class PhotoStore {
  PhotoStore._();

  static const String _folderName = 'photos';

  static Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_folderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Копирует выбранный файл в постоянное хранилище и возвращает путь.
  /// Если [source] равен null или файл отсутствует — возвращает null.
  static Future<String?> save(File? source) async {
    if (source == null || !await source.exists()) return null;
    final dir = await _dir();
    final ext = _extension(source.path);
    final name = 'img_${DateTime.now().microsecondsSinceEpoch}$ext';
    final target = File('${dir.path}/$name');
    await source.copy(target.path);
    return target.path;
  }

  /// Удаляет ранее сохранённый файл, если он лежит в нашем хранилище.
  static Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Файл мог быть удалён ранее — это не критично.
    }
  }

  static String _extension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return '.jpg';
    final ext = path.substring(dot).toLowerCase();
    // Оставляем только разумные расширения изображений.
    const allowed = {'.jpg', '.jpeg', '.png', '.webp', '.heic', '.gif'};
    return allowed.contains(ext) ? ext : '.jpg';
  }
}
