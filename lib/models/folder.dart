/// Папка для группировки QR-кодов (Магистраль, Переупаковка, Буферы, Сортировка ...).
class Folder {
  final String id;
  String name;
  String emoji;
  int order;

  Folder({
    required this.id,
    required this.name,
    this.emoji = '📁',
    this.order = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'order': order,
      };

  factory Folder.fromJson(Map<String, dynamic> json) => Folder(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: (json['emoji'] as String?) ?? '📁',
        order: (json['order'] as int?) ?? 0,
      );

  Folder copyWith({String? name, String? emoji, int? order}) => Folder(
        id: id,
        name: name ?? this.name,
        emoji: emoji ?? this.emoji,
        order: order ?? this.order,
      );
}
