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

/// Konvoy kodu: karışan harfler (0/O, 1/I/L) yok. Ekranda "K7·42X" gibi gösterilir.
String newConvoyCode() {
  const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  return List.generate(6, (_) => chars[_rand.nextInt(chars.length)]).join();
}

/// Kullanıcının yazdığı kodu sadeleştirir ("k7·42 x" → "K742X").
String normalizeCode(String input) {
  return input
      .toUpperCase()
      .replaceAll('İ', 'I')
      .replaceAll(RegExp(r'[^A-Z0-9]'), '');
}

/// "K742XA" → "K74·2XA"
String prettyCode(String code) =>
    code.length == 6 ? '${code.substring(0, 3)}·${code.substring(3)}' : code;
