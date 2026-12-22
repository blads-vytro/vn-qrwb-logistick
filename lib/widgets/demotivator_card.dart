import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Виджет QR-кода в стиле классического демотиватора:
/// белая рамка, QR по центру и чёрная подпись снизу.
class DemotivatorCard extends StatelessWidget {
  const DemotivatorCard({
    super.key,
    required this.data,
    this.caption = '',
    this.size = 260,
  });

  final String data;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasData = data.trim().isNotEmpty;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black, width: 4),
            ),
            child: hasData
                ? QrImageView(
                    data: data,
                    version: QrVersions.auto,
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.all(8),
                  )
                : const Center(
                    child: Text(
                      'Нет данных',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
          ),
          if (caption.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
