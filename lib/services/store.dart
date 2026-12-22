import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/app_settings.dart';
import '../models/folder.dart';
import '../models/qr_item.dart';
import 'photo_store.dart';

/// Локальное хранилище приложения. Всё лежит в одном JSON-файле
/// в документах приложения — интернет не требуется.
///
/// Наследуется от [ChangeNotifier], чтобы интерфейс автоматически
/// перерисовывался при изменениях.
class Store extends ChangeNotifier {
  static final Store instance = Store._internal();
  Store._internal();

  static const int _schemaVersion = 1;

  final List<Folder> folders = [];
  final List<QrItem> items = [];
  AppSettings settings = AppSettings();

  bool _loaded = false;
  File? _file;

  bool get isLoaded => _loaded;

  Future<File> _dataFile() async {
    if (_file != null) return _file!;
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/magistal_data.json');
    return _file!;
  }

  Future<void> init() async {
    if (_loaded) return;
    final file = await _dataFile();
    if (await file.exists()) {
      try {
        final raw = await file.readAsString();
        _fromJsonMap(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _seedDefaults();
      }
    } else {
      _seedDefaults();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final file = await _dataFile();
    await file.writeAsString(_toJsonString());
  }

  Future<void> save() async {
    await _persist();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Папки
  // ---------------------------------------------------------------------------

  List<Folder> get sortedFolders {
    final list = [...folders];
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  List<QrItem> itemsForFolder(String folderId) {
    final list = items.where((e) => e.folderId == folderId).toList();
    list.sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      if (byOrder != 0) return byOrder;
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  Folder addFolder(String name, {String emoji = '📁'}) {
    final folder = Folder(
      id: _newId(),
      name: name,
      emoji: emoji,
      order: folders.length,
    );
    folders.add(folder);
    save();
    return folder;
  }

  void updateFolder(Folder folder) {
    final idx = folders.indexWhere((f) => f.id == folder.id);
    if (idx != -1) {
      folders[idx] = folder;
      save();
    }
  }

  void deleteFolder(String folderId) {
    final removed = items.where((e) => e.folderId == folderId).toList();
    folders.removeWhere((f) => f.id == folderId);
    items.removeWhere((e) => e.folderId == folderId);
    for (final e in removed) {
      if (e.hasImage) PhotoStore.delete(e.imagePath);
    }
    save();
  }

  /// Меняет порядок папок (перетаскиванием на главном экране).
  void reorderFolders(int oldIndex, int newIndex) {
    final list = sortedFolders;
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = list.removeAt(oldIndex);
    final clamped = newIndex.clamp(0, list.length).toInt();
    list.insert(clamped, moved);
    for (var i = 0; i < list.length; i++) {
      list[i].order = i;
    }
    save();
  }

  // ---------------------------------------------------------------------------
  // QR-коды
  // ---------------------------------------------------------------------------

  QrItem addItem({
    required String title,
    required String data,
    String caption = '',
    required String folderId,
    String imagePath = '',
  }) {
    final nextOrder = itemsForFolder(folderId).length;
    final item = QrItem(
      id: _newId(),
      title: title,
      data: data,
      caption: caption,
      folderId: folderId,
      imagePath: imagePath,
      order: nextOrder,
    );
    items.add(item);
    save();
    return item;
  }

  /// Меняет порядок QR-кодов внутри папки.
  void reorderItems(String folderId, int oldIndex, int newIndex) {
    final list = itemsForFolder(folderId);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = list.removeAt(oldIndex);
    final clamped = newIndex.clamp(0, list.length).toInt();
    list.insert(clamped, moved);
    for (var i = 0; i < list.length; i++) {
      list[i].order = i;
    }
    save();
  }

  void updateItem(QrItem item) {
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      items[idx] = item;
      save();
    }
  }

  void deleteItem(String itemId) {
    final removed = items.where((e) => e.id == itemId).toList();
    items.removeWhere((e) => e.id == itemId);
    for (final e in removed) {
      if (e.hasImage) PhotoStore.delete(e.imagePath);
    }
    save();
  }

  // ---------------------------------------------------------------------------
  // Настройки
  // ---------------------------------------------------------------------------

  void updateSettings(AppSettings newSettings) {
    settings = newSettings;
    save();
  }

  // ---------------------------------------------------------------------------
  // Экспорт / импорт
  // ---------------------------------------------------------------------------

  String _toJsonString() => JsonEncoder.withIndent('  ').convert({
        'schemaVersion': _schemaVersion,
        'settings': settings.toJson(),
        'folders': folders.map((f) => f.toJson()).toList(),
        'items': items.map((e) => e.toJson()).toList(),
      });

  /// Строка JSON для выгрузки наружу.
  String exportJson() => _toJsonString();

  void _fromJsonMap(Map<String, dynamic> map) {
    folders
      ..clear()
      ..addAll(((map['folders'] as List?) ?? [])
          .map((e) => Folder.fromJson(e as Map<String, dynamic>)));
    items
      ..clear()
      ..addAll(((map['items'] as List?) ?? [])
          .map((e) => QrItem.fromJson(e as Map<String, dynamic>)));
    settings = AppSettings.fromJson(
        (map['settings'] as Map<String, dynamic>?) ?? const {});
    if (folders.isEmpty && items.isEmpty) {
      _seedDefaults();
    }
  }

  /// Импорт данных из JSON. По умолчанию данные заменяются.
  Future<void> importJson(String raw, {bool merge = false}) async {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    if (!merge) {
      _fromJsonMap(map);
    } else {
      final importedFolders = ((map['folders'] as List?) ?? [])
          .map((e) => Folder.fromJson(e as Map<String, dynamic>))
          .toList();
      final importedItems = ((map['items'] as List?) ?? [])
          .map((e) => QrItem.fromJson(e as Map<String, dynamic>))
          .toList();
      // Переименовываем папки с конфликтом имён, чтобы не терять данные.
      for (final f in importedFolders) {
        var name = f.name;
        var suffix = 1;
        while (folders.any((e) => e.name == name)) {
          name = '${f.name} ($suffix)';
          suffix++;
        }
        folders.add(Folder(
          id: f.id,
          name: name,
          emoji: f.emoji,
          order: folders.length,
        ));
      }
      items.addAll(importedItems);
    }
    await save();
  }

  void _seedDefaults() {
    folders.clear();
    items.clear();

    final mag = addFolder('Магистраль', emoji: '🚚');
    final repack = addFolder('Переупаковка', emoji: '📦');
    final buffers = addFolder('Буферы', emoji: '🅿️');
    final sorting = addFolder('Сортировка', emoji: '🔀');

    // Предустановленные QR-коды (данные пользователь заполнит позже).
    addItem(title: 'Буфер Радумли', data: '', folderId: buffers.id);
    addItem(title: 'Буфер Бора', data: '', folderId: buffers.id);
    addItem(title: 'Буфер разгрузки', data: '', folderId: buffers.id);
    addItem(title: 'Буфер предсортировки', data: '', folderId: buffers.id);
    addItem(title: 'Ворота Радумли', data: '', folderId: mag.id);
    addItem(title: 'Ворота Бора', data: '', folderId: mag.id);

    save();
  }

  String _newId() =>
      DateTime.now().microsecondsSinceEpoch.toString() +
      (identityHashCode(Object()).toString());
}
