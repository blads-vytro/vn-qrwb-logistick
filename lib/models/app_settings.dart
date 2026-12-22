/// Пользовательские настройки приложения.
class AppSettings {
  /// Имя сотрудника (отображается рядом с аватаркой).
  String userName;

  /// Цифры бейджа сотрудника (из них строится QR).
  String badgeDigits;

  /// Подпись под QR-кодом бейджа (демотиватор).
  String badgeCaption;

  /// Эмодзи-аватар.
  String avatarEmoji;

  AppSettings({
    this.userName = 'Сотрудник',
    this.badgeDigits = '',
    this.badgeCaption = '',
    this.avatarEmoji = '👷',
  });

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'badgeDigits': badgeDigits,
        'badgeCaption': badgeCaption,
        'avatarEmoji': avatarEmoji,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        userName: (json['userName'] as String?) ?? 'Сотрудник',
        badgeDigits: (json['badgeDigits'] as String?) ?? '',
        badgeCaption: (json['badgeCaption'] as String?) ?? '',
        avatarEmoji: (json['avatarEmoji'] as String?) ?? '👷',
      );
}
