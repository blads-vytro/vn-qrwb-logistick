import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_settings.dart';
import '../services/photo_store.dart';
import '../services/store.dart';

/// Настройки: данные сотрудника, бейдж и экспорт/импорт конфигурации.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.focusBadge = false});

  /// Автофокус на поле цифр бейджа.
  final bool focusBadge;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name;
  late final TextEditingController _digits;
  late final TextEditingController _caption;
  late final TextEditingController _emoji;
  final FocusNode _badgeFocus = FocusNode();

  /// Путь к выбранному фото-аватару (пусто — используется эмодзи).
  String _avatarImagePath = '';

  @override
  void initState() {
    super.initState();
    final s = Store.instance.settings;
    _name = TextEditingController(text: s.userName);
    _digits = TextEditingController(text: s.badgeDigits);
    _caption = TextEditingController(text: s.badgeCaption);
    _emoji = TextEditingController(text: s.avatarEmoji);
    _avatarImagePath = s.avatarImagePath;
    if (widget.focusBadge) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _badgeFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _digits.dispose();
    _caption.dispose();
    _emoji.dispose();
    _badgeFocus.dispose();
    super.dispose();
  }

  void _saveSettings() {
    Store.instance.updateSettings(AppSettings(
      userName: _name.text.trim().isEmpty ? 'Сотрудник' : _name.text.trim(),
      badgeDigits: _digits.text.trim(),
      badgeCaption: _caption.text.trim(),
      avatarEmoji: _emoji.text.trim().isEmpty ? '👷' : _emoji.text.trim(),
      avatarImagePath: _avatarImagePath,
    ));
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;
      final saved = await PhotoStore.save(File(picked.path));
      if (saved == null) return;
      // Удаляем прежнее фото, чтобы не копить мусор.
      final old = _avatarImagePath;
      setState(() => _avatarImagePath = saved);
      _saveSettings();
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

  Future<void> _removeAvatar() async {
    final old = _avatarImagePath;
    setState(() => _avatarImagePath = '');
    _saveSettings();
    await PhotoStore.delete(old);
  }

  Future<void> _chooseAvatarSource() async {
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
      await _pickAvatar(source);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('Сотрудник'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Имя',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveSettings(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emoji,
            decoration: const InputDecoration(
              labelText: 'Аватар (эмодзи)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveSettings(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _AvatarPreview(
                imagePath: _avatarImagePath,
                emoji: _emoji.text.trim().isEmpty ? '👷' : _emoji.text.trim(),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _chooseAvatarSource,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(
                        _avatarImagePath.isEmpty
                            ? 'Поставить своё фото'
                            : 'Заменить фото',
                      ),
                    ),
                    if (_avatarImagePath.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _removeAvatar,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Удалить фото'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionTitle('QR-бейдж'),
          TextField(
            controller: _digits,
            focusNode: _badgeFocus,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Цифры бейджа',
              hintText: 'Только цифры',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveSettings(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _caption,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Подпись-демотиватор под бейджем',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveSettings(),
          ),
          const SizedBox(height: 28),
          const _SectionTitle('Данные и перенос'),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.ios_share),
            label: const Text('Экспорт настроек и QR-кодов'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _import,
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Импорт из файла'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _showExportText,
            icon: const Icon(Icons.code),
            label: const Text('Показать JSON для копирования'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Сбросить к настройкам по умолчанию'),
          ),
        ],
      ),
    );
  }

  Future<void> _export() async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/magistal_backup_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(Store.instance.exportJson());
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Настройки QR-склада',
    );
  }

  Future<void> _showExportText() async {
    final json = Store.instance.exportJson();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('JSON настроек'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: json));
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Скопировано в буфер')),
              );
            },
            child: const Text('Копировать'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    final raw = await File(path).readAsString();
    try {
      await Store.instance.importJson(raw);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Данные импортированы')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка импорта: $e')),
        );
      }
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Сбросить всё?'),
        content: const Text(
          'Все папки, QR-коды и настройки будут заменены значениями '
          'по умолчанию.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Store.instance.importJson(
        '{"schemaVersion":1,"settings":{},"folders":[],"items":[]}',
      );
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 13,
            letterSpacing: 1.2,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
}

/// Круглый предпросмотр аватара (фото или эмодзи).
class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({required this.imagePath, required this.emoji});

  final String imagePath;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = imagePath.trim();
    final file = path.isEmpty ? null : File(path);
    final hasPhoto = file != null && file.existsSync();

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primaryContainer,
        border: Border.all(color: scheme.primary.withOpacity(0.4), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? Image.file(file, fit: BoxFit.cover)
          : Center(
              child: Text(emoji, style: const TextStyle(fontSize: 34)),
            ),
    );
  }
}
