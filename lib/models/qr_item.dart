/// QR-код, созданный пользователем. Содержит данные (цифры/текст) и
/// необязательную подпись в стиле демотиватора.
class QrItem {
  final String id;
  String title;
  String data;
  String caption;
  String folderId;

  /// Порядок отображения внутри папки (меньше — выше).
  int order;
  final DateTime createdAt;

  QrItem({
    required this.id,
    required this.title,
    required this.data,
    this.caption = '',
    required this.folderId,
    this.order = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'data': data,
        'caption': caption,
        'folderId': folderId,
        'order': order,
        'createdAt': createdAt.toIso8601String(),
      };

  factory QrItem.fromJson(Map<String, dynamic> json) => QrItem(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        data: (json['data'] as String?) ?? '',
        caption: (json['caption'] as String?) ?? '',
        folderId: (json['folderId'] as String?) ?? '',
        order: (json['order'] as int?) ?? 0,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );

  QrItem copyWith({
    String? title,
    String? data,
    String? caption,
    String? folderId,
    int? order,
  }) =>
      QrItem(
        id: id,
        title: title ?? this.title,
        data: data ?? this.data,
        caption: caption ?? this.caption,
        folderId: folderId ?? this.folderId,
        order: order ?? this.order,
        createdAt: createdAt,
      );
}
