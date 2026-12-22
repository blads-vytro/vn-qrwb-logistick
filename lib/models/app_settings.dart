/// Пользовательские настройки приложения.
class AppSettings {
  /// Имя сотрудника (отображается рядом с аватаркой).
  String userName;

  /// Цифры бейджа сотрудника (из них строится QR).
  String badgeDigits;

  /// Подпись под QR-кодом бейджа (демотиватор).
  String badgeCaption;

  /// Эмодзи-аватар (используется, если не задано фото).
  String avatarEmoji;

  /// Путь к фото-аватару внутри документов приложения (пусто — нет фото).
  String avatarImagePath;

  AppSettings({
    this.userName = 'Сотрудник',
    this.badgeDigits = '',
    this.badgeCaption = '',
    this.avatarEmoji = '👷',
    this.avatarImagePath = '',
  });

  /// Задано ли собственное фото вместо эмодзи.
  bool get hasAvatarPhoto => avatarImagePath.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'badgeDigits': badgeDigits,
        'badgeCaption': badgeCaption,
        'avatarEmoji': avatarEmoji,
        'avatarImagePath': avatarImagePath,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        userName: (json['userName'] as String?) ?? 'Сотрудник',
        badgeDigits: (json['badgeDigits'] as String?) ?? '',
        badgeCaption: (json['badgeCaption'] as String?) ?? '',
        avatarEmoji: (json['avatarEmoji'] as String?) ?? '👷',
        avatarImagePath: (json['avatarImagePath'] as String?) ?? '',
      );
}
