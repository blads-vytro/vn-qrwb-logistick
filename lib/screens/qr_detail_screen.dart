import 'dart:io';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/store.dart';
import '../widgets/demotivator_card.dart';
import 'qr_editor_screen.dart';

/// Просмотр QR-кода: демотиватор, сохранение картинки и передача.
class QrDetailScreen extends StatelessWidget {
  const QrDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final item = store.items.where((e) => e.id == itemId).firstOrNull;
        if (item == null) {
          return const Scaffold(
            body: Center(child: Text('QR-код удалён')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(item.title),
            actions: [
              IconButton(
                tooltip: 'Редактировать',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QrEditorScreen(
                      folderId: item.folderId,
                      item: item,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _QrDetailBody(
            data: item.data,
            caption: item.caption,
            title: item.title,
            imagePath: item.imagePath,
          ),
        );
      },
    );
  }
}

class _QrDetailBody extends StatefulWidget {
  const _QrDetailBody({
    required this.data,
    required this.caption,
    required this.title,
    required this.imagePath,
  });

  final String data;
  final String caption;
  final String title;
  final String imagePath;

  @override
  State<_QrDetailBody> createState() => _QrDetailBodyState();
}

class _QrDetailBodyState extends State<_QrDetailBody> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final hasData = widget.data.trim().isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (widget.imagePath.isNotEmpty &&
                      File(widget.imagePath).existsSync())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(
                          File(widget.imagePath),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  RepaintBoundary(
                    key: _boundaryKey,
                    child: DemotivatorCard(
                      data: widget.data,
                      caption: widget.caption,
                      size: 280,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            children: [
              if (widget.data.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    widget.data,
                    style: const TextStyle(fontSize: 18, letterSpacing: 1.5),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: hasData && !_busy ? _saveImage : null,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Картинка'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasData && !_busy ? _shareImage : null,
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Поделиться'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _shareImage() async {
    final file = await _captureToFile();
    if (file == null) return;
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: widget.title,
    );
  }

  Future<void> _saveImage() async {
    final file = await _captureToFile();
    if (file == null) return;
    // Сохраняем в документы приложения и предлагаем поделиться,
    // чтобы пользователь мог отправить в галерею/мессенджер.
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      subject: 'Сохранить QR: ${widget.title}',
    );
  }

  Future<File?> _captureToFile() async {
    setState(() => _busy = true);
    try {
      final boundary = _boundaryKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/qr_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);
      return file;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось сохранить: $e')),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
