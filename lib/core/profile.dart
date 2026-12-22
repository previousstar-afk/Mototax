import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Bu telefonun sahibi. İlk açılışta ad (ve isteğe bağlı telefon) girilir.
class Profile {
  Profile._(this.id, this.name, this.phone);

  final String id;
  String name;
  String phone;

  static Profile? _current;
  static Profile get me => _current!;
  static bool get isSet => _current != null && _current!.name.trim().isNotEmpty;

  static const _kId = 'profile.id';
  static const _kName = 'profile.name';
  static const _kPhone = 'profile.phone';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kId);
    if (id == null || id.isEmpty) {
      id = randomId(12);
      await prefs.setString(_kId, id);
    }
    _current = Profile._(id, prefs.getString(_kName) ?? '', prefs.getString(_kPhone) ?? '');
  }

  static Future<void> save({required String name, required String phone}) async {
    final prefs = await SharedPreferences.getInstance();
    _current!
      ..name = name.trim()
      ..phone = phone.trim();
    await prefs.setString(_kName, _current!.name);
    await prefs.setString(_kPhone, _current!.phone);
  }

  String get letter => name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
}

final _rand = Random.secure();

/// Küçük harf ve rakamlardan rastgele kimlik.
String randomId(int length) {
  const chars = 'abcdefghijkmnopqrstuvwxyz23456789';
  return List.generate(length, (_) => chars[_rand.nextInt(chars.length)]).join();
}

/// Konvoy kodu: düz 6 rakam (başında sıfır yok).
String newConvoyCode() => '${100000 + _rand.nextInt(900000)}';

/// Yazılan ya da mesajdan yapıştırılan koddan sadece rakamları alır.
String normalizeCode(String input) => input.replaceAll(RegExp(r'\D'), '');
