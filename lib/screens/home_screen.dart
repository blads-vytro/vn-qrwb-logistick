import 'package:flutter/material.dart';

import '../models/folder.dart';
import '../services/store.dart';
import '../widgets/badge_avatar.dart';
import 'folder_screen.dart';
import 'quick_qr_screen.dart';
import 'scanner_screen.dart';
import 'settings_screen.dart';

/// Главный экран: аватарка с бейджем и список папок с QR-кодами.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final folders = store.sortedFolders;
        return Scaffold(
          appBar: AppBar(
            title: const Text('QR склад WB'),
            actions: [
              IconButton(
                tooltip: 'Сканер',
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ScannerScreen()),
                ),
              ),
              IconButton(
                tooltip: 'Настройки',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QuickQrScreen()),
            ),
            icon: const Icon(Icons.qr_code_2),
            label: const Text('QR'),
          ),
          body: RefreshIndicator(
            onRefresh: store.save,
            child: ReorderableListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              header: Column(
                children: [
                  BadgeAvatar(
                    onEdit: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(focusBadge: true),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Row(
                      children: [
                        const Text(
                          'Папки',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () => _createFolder(context),
                          icon: const Icon(Icons.create_new_folder_outlined),
                          label: const Text('Папка'),
                        ),
                      ],
                    ),
                  ),
                  if (folders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Пока нет папок')),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Долгое нажатие — изменить папку, '
                        'перетаскивание — порядок',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              footer: const SizedBox(height: 90),
              itemCount: folders.length,
              onReorder: (oldIndex, newIndex) =>
                  store.reorderFolders(oldIndex, newIndex),
              itemBuilder: (context, i) => _FolderTile(
                key: ValueKey(folders[i].id),
                folder: folders[i],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _createFolder(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _TextInputDialog(
        title: 'Новая папка',
        hint: 'Например: Переупаковка',
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      Store.instance.addFolder(name.trim());
    }
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({super.key, required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final count = store.itemsForFolder(folder.id).length;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Text(folder.emoji, style: const TextStyle(fontSize: 30)),
        title: Text(
          folder.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('QR-кодов: $count'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FolderScreen(folderId: folder.id),
          ),
        ),
        onLongPress: () => _folderMenu(context, folder),
      ),
    );
  }

  Future<void> _folderMenu(BuildContext context, Folder folder) async {
    final store = Store.instance;
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Переименовать'),
              onTap: () async {
                Navigator.pop(context);
                final name = await showDialog<String>(
                  context: context,
                  builder: (_) => _TextInputDialog(
                    title: 'Переименовать папку',
                    initial: folder.name,
                  ),
                );
                if (name != null && name.trim().isNotEmpty) {
                  store.updateFolder(folder.copyWith(name: name.trim()));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.emoji_emotions_outlined),
              title: const Text('Изменить эмодзи'),
              onTap: () async {
                Navigator.pop(context);
                final emoji = await showDialog<String>(
                  context: context,
                  builder: (_) => _EmojiDialog(initial: folder.emoji),
                );
                if (emoji != null && emoji.trim().isNotEmpty) {
                  store.updateFolder(folder.copyWith(emoji: emoji.trim()));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Удалить папку и её QR-коды'),
              onTap: () {
                Navigator.pop(context);
                store.deleteFolder(folder.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    this.hint,
    this.initial,
  });

  final String title;
  final String? hint;
  final String? initial;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}

/// Диалог выбора эмодзи для папки: набор популярных + ручной ввод.
class _EmojiDialog extends StatefulWidget {
  const _EmojiDialog({required this.initial});

  final String initial;

  @override
  State<_EmojiDialog> createState() => _EmojiDialogState();
}

class _EmojiDialogState extends State<_EmojiDialog> {
  static const List<String> _presets = [
    '📁', '📦', '🚚', '🅿️', '🔀', '📊', '📦', '🗂️', '🚧', '🛒',
    '🏭', '📌', '📍', '⭐', '🔥', '✅', '⚠️', '🔄', '📥', '📤',
    '🧊', '❄️', '🌡️', '⚡', '🔧', '🛠️', '🚛', '🚜', '🏷️', '📝',
  ];

  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Эмодзи папки'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: _presets
                  .map(
                    (e) => InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _controller.text = e),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(e, style: const TextStyle(fontSize: 26)),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26),
              decoration: const InputDecoration(
                labelText: 'Свой эмодзи',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
