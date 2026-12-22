import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/folder.dart';
import '../services/image_export.dart';
import '../services/store.dart';
import '../widgets/demotivator_card.dart';

/// Отдельный генератор QR-кода: вводим данные и подпись, сразу видим QR.
/// Можно поделиться картинкой или сохранить код в любую папку.
class QuickQrScreen extends StatefulWidget {
  const QuickQrScreen({super.key});

  @override
  State<QuickQrScreen> createState() => _QuickQrScreenState();
}

class _QuickQrScreenState extends State<QuickQrScreen> {
  final TextEditingController _data = TextEditingController();
  final TextEditingController _caption = TextEditingController();
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  @override
  void dispose() {
    _data.dispose();
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasData = _data.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Быстрый QR')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _data,
            autofocus: true,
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
              labelText: 'Подпись-демотиватор (необязательно)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          Center(
            child: RepaintBoundary(
              key: _boundaryKey,
              child: DemotivatorCard(
                data: _data.text,
                caption: _caption.text,
                size: 260,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: hasData ? _copyData : null,
                  icon: const Icon(Icons.copy),
                  label: const Text('Копировать'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: hasData && !_busy ? _share : null,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Поделиться'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: hasData ? _saveToFolder : null,
            icon: const Icon(Icons.save_alt),
            label: const Text('Сохранить в папку'),
          ),
        ],
      ),
    );
  }

  void _copyData() {
    Clipboard.setData(ClipboardData(text: _data.text.trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Данные скопированы')),
    );
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final file = await captureBoundaryToPng(_boundaryKey);
      if (file == null) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: _data.text.trim(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось поделиться: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveToFolder() async {
    final store = Store.instance;
    final folders = store.sortedFolders;
    if (folders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала создайте папку на главном экране')),
      );
      return;
    }
    final folder = await showModalBottomSheet<Folder>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Куда сохранить QR?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...folders.map(
              (f) => ListTile(
                leading: Text(f.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(f.name),
                onTap: () => Navigator.pop(context, f),
              ),
            ),
          ],
        ),
      ),
    );
    if (folder == null) return;

    store.addItem(
      title: _caption.text.trim().isEmpty
          ? 'Быстрый QR'
          : _caption.text.trim(),
      data: _data.text.trim(),
      caption: _caption.text.trim(),
      folderId: folder.id,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Сохранено в «${folder.name}»')),
      );
    }
  }
}
