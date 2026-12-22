import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/qr_item.dart';
import '../services/photo_store.dart';
import '../services/store.dart';
import '../widgets/demotivator_card.dart';

/// Экран создания/редактирования QR-кода с подписью-демотиватором.
class QrEditorScreen extends StatefulWidget {
  const QrEditorScreen({
    super.key,
    required this.folderId,
    this.item,
  });

  final String folderId;

  /// Если передан — редактируем, иначе создаём новый.
  final QrItem? item;

  @override
  State<QrEditorScreen> createState() => _QrEditorScreenState();
}

class _QrEditorScreenState extends State<QrEditorScreen> {
  late final TextEditingController _title =
      TextEditingController(text: widget.item?.title ?? '');
  late final TextEditingController _data =
      TextEditingController(text: widget.item?.data ?? '');
  late final TextEditingController _caption =
      TextEditingController(text: widget.item?.caption ?? '');

  /// Путь к прикреплённому фото (пусто — фото нет).
  late String _imagePath = widget.item?.imagePath ?? '';

  bool get _isEdit => widget.item != null;

  @override
  void dispose() {
    _title.dispose();
    _data.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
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
      final old = _imagePath;
      setState(() => _imagePath = saved);
      if (old.isNotEmpty && old != saved) {
        await PhotoStore.delete(old);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось выбрать фото: $e')),
        );
      }
    }
  }

  Future<void> _choosePhotoSource() async {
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
    if (source != null) {
      await _pickPhoto(source);
    }
  }

  Future<void> _removePhoto() async {
    final old = _imagePath;
    setState(() => _imagePath = '');
    await PhotoStore.delete(old);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Редактировать QR' : 'Новый QR-код'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Название',
              hintText: 'Например: Буфер Радумли',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _data,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Данные QR (цифры или текст)',
              hintText: 'Например: 123456789',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _caption,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Подпись-демотиватор',
              hintText: 'Например: РАЗГРУЗКА ЗА 15 МИНУТ',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          const Text('Фотография',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_imagePath.isNotEmpty && File(_imagePath).existsSync())
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_imagePath),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _choosePhotoSource,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _imagePath.isEmpty ? 'Добавить фото' : 'Заменить фото',
                  ),
                ),
              ),
              if (_imagePath.isNotEmpty) ...[
                const SizedBox(width: 12),
                IconButton.outlined(
                  tooltip: 'Удалить фото',
                  onPressed: _removePhoto,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const Text('Предпросмотр',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DemotivatorCard(
                data: _data.text,
                caption: _caption.text,
                size: 240,
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_isEdit ? 'Сохранить' : 'Создать QR'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final store = Store.instance;
    final title = _title.text.trim();
    final data = _data.text.trim();
    final caption = _caption.text.trim();

    if (data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите данные QR-кода')),
      );
      return;
    }

    if (_isEdit) {
      store.updateItem(widget.item!.copyWith(
        title: title,
        data: data,
        caption: caption,
        imagePath: _imagePath,
      ));
    } else {
      store.addItem(
        title: title.isEmpty ? 'QR-код' : title,
        data: data,
        caption: caption,
        folderId: widget.folderId,
        imagePath: _imagePath,
      );
    }
    if (mounted) Navigator.pop(context);
  }
}
