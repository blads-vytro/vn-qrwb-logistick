/// QR-код, созданный пользователем. Содержит данные (цифры/текст) и
/// необязательную подпись в стиле демотиватора.
class QrItem {
  final String id;
  String title;
  String data;
  String caption;
  String folderId;

  /// Путь к прикреплённой фотографии внутри документов приложения
  /// (пусто — фото нет).
  String imagePath;

  /// Порядок отображения внутри папки (меньше — выше).
  int order;
  final DateTime createdAt;

  QrItem({
    required this.id,
    required this.title,
    required this.data,
    this.caption = '',
    required this.folderId,
    this.imagePath = '',
    this.order = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Прикреплено ли к элементу фото.
  bool get hasImage => imagePath.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'data': data,
        'caption': caption,
        'folderId': folderId,
        'imagePath': imagePath,
        'order': order,
        'createdAt': createdAt.toIso8601String(),
      };

  factory QrItem.fromJson(Map<String, dynamic> json) => QrItem(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        data: (json['data'] as String?) ?? '',
        caption: (json['caption'] as String?) ?? '',
        folderId: (json['folderId'] as String?) ?? '',
        imagePath: (json['imagePath'] as String?) ?? '',
        order: (json['order'] as int?) ?? 0,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );

  QrItem copyWith({
    String? title,
    String? data,
    String? caption,
    String? folderId,
    String? imagePath,
    int? order,
  }) =>
      QrItem(
        id: id,
        title: title ?? this.title,
        data: data ?? this.data,
        caption: caption ?? this.caption,
        folderId: folderId ?? this.folderId,
        imagePath: imagePath ?? this.imagePath,
        order: order ?? this.order,
        createdAt: createdAt,
      );
}
