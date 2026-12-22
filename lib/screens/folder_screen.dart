import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/qr_item.dart';
import '../services/photo_store.dart';
import '../services/store.dart';
import 'qr_detail_screen.dart';
import 'qr_editor_screen.dart';

/// Экран папки: список QR-кодов внутри.
class FolderScreen extends StatelessWidget {
  const FolderScreen({super.key, required this.folderId});

  final String folderId;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final folder =
            store.folders.where((f) => f.id == folderId).firstOrNull;
        final items = store.itemsForFolder(folderId);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              folder == null ? 'Папка' : '${folder.emoji}  ${folder.name}',
            ),
            actions: [
              if (folder != null)
                IconButton(
                  tooltip: 'Добавить фото',
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: () => _addPhoto(context),
                ),
            ],
          ),
          floatingActionButton: folder == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _addQr(context),
                  icon: const Icon(Icons.add),
                  label: const Text('QR'),
                ),
          body: items.isEmpty
              ? const Center(
                  child: Text('В этой папке пока нет QR-кодов'),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 90),
                  itemCount: items.length,
                  onReorder: (oldIndex, newIndex) =>
                      store.reorderItems(folderId, oldIndex, newIndex),
                  itemBuilder: (context, i) => _QrTile(
                    key: ValueKey(items[i].id),
                    item: items[i],
                  ),
                ),
        );
      },
    );
  }

  Future<void> _addQr(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrEditorScreen(folderId: folderId),
      ),
    );
  }

  /// Добавляет в папку элемент-фотографию (без QR-кода).
  Future<void> _addPhoto(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Выбрать из галереи'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Сделать фото'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final saved = await PhotoStore.save(File(picked.path));
      if (saved == null) return;
      Store.instance.addItem(
        title: 'Фото',
        data: '',
        folderId: folderId,
        imagePath: saved,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось добавить фото: $e')),
        );
      }
    }
  }
}

class _QrTile extends StatelessWidget {
  const _QrTile({super.key, required this.item});

  final QrItem item;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final empty = item.data.trim().isEmpty;
    final hasPhoto =
        item.imagePath.isNotEmpty && File(item.imagePath).existsSync();
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: ListTile(
        leading: hasPhoto
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(item.imagePath),
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              )
            : const Icon(Icons.qr_code_2_rounded, size: 34),
        title: Text(
          item.title.isEmpty ? '(без названия)' : item.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          empty ? 'Данные не заполнены' : item.data,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: 'Удалить',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _confirmDelete(context, store),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => QrDetailScreen(itemId: item.id),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Store store) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить QR-код?'),
        content: Text(item.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) store.deleteItem(item.id);
  }
}
