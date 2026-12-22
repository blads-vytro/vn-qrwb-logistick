import 'dart:io';

import 'package:flutter/material.dart';

import '../services/store.dart';
import 'demotivator_card.dart';

/// Аватарка сотрудника. При нажатии разворачивается QR-бейдж,
/// построенный из введённых цифр.
class BadgeAvatar extends StatefulWidget {
  const BadgeAvatar({super.key, this.onEdit});

  /// Вызывается при нажатии «Изменить бейдж».
  final VoidCallback? onEdit;

  @override
  State<BadgeAvatar> createState() => _BadgeAvatarState();
}

class _BadgeAvatarState extends State<BadgeAvatar>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final settings = store.settings;
    final scheme = Theme.of(context).colorScheme;
    final hasDigits = settings.badgeDigits.trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: _AvatarCircle(
                    emoji: settings.avatarEmoji,
                    imagePath: settings.avatarImagePath,
                    scheme: scheme,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.userName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasDigits
                            ? 'Бейдж: ${settings.badgeDigits}'
                            : 'Цифры бейджа не заданы',
                        style: TextStyle(
                          color: scheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _expanded ? 'Свернуть' : 'Показать QR',
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.qr_code_2_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Изменить бейдж',
                  onPressed: widget.onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: _expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: DemotivatorCard(
                        data: settings.badgeDigits,
                        caption: settings.badgeCaption,
                        size: 220,
                      ),
                    ),
                    if (!hasDigits)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'Нажмите «Изменить бейдж», чтобы ввести цифры.',
                          style: TextStyle(
                            color: scheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Кружок аватара: собственное фото, если оно задано, иначе эмодзи.
class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.emoji,
    required this.imagePath,
    required this.scheme,
  });

  final String emoji;
  final String imagePath;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final path = imagePath.trim();
    final file = path.isEmpty ? null : File(path);
    final hasPhoto = file != null && file.existsSync();

    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primaryContainer,
        border: Border.all(color: scheme.primary.withOpacity(0.4), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? Image.file(
              file,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(emoji, style: const TextStyle(fontSize: 32)),
              ),
            )
          : Center(
              child: Text(emoji, style: const TextStyle(fontSize: 32)),
            ),
    );
  }
}
