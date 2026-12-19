import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

/// Ortak müzik: lider bir internet radyosu seçer, katılan herkesin telefonu
/// aynı yayını çalar (canlı yayın olduğu için herkes aynı şeyi duyar).
/// Kanal listesi: Radio Browser (ücretsiz, açık radyo dizini).
class Station {
  Station({required this.name, required this.url, this.tags = '', this.country = ''});

  final String name;
  final String url;
  final String tags;
  final String country;

  Map<String, dynamic> toJson() => {'n': name, 'u': url, 't': tags};

  static Station fromJson(Map<String, dynamic> j) => Station(
        name: j['n'] as String? ?? '',
        url: j['u'] as String? ?? '',
        tags: j['t'] as String? ?? '',
      );
}

const _ua = {'User-Agent': 'MotoCall/0.2 (github.com/previousstar-afk/Mototax)'};

/// Radyo kanalı arama. [query] boşsa Türkiye'nin en çok dinlenenleri gelir.
Future<List<Station>> searchStations(String query) async {
  final params = <String, String>{
    'order': 'clickcount',
    'reverse': 'true',
    'limit': '40',
    'hidebroken': 'true',
    'is_https': 'true',
  };
  if (query.trim().isEmpty) {
    params['countrycode'] = 'TR';
  } else {
    params['name'] = query.trim();
  }
  Object? lastError;
  for (final host in ['de1.api.radio-browser.info', 'de2.api.radio-browser.info', 'fi1.api.radio-browser.info']) {
    try {
      final uri = Uri.https(host, '/json/stations/search', params);
      final res = await http.get(uri, headers: _ua).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) continue;
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      final seen = <String>{};
      final out = <Station>[];
      for (final s in list) {
        final url = (s['url_resolved'] ?? s['url'] ?? '').toString();
        final name = (s['name'] ?? '').toString().trim();
        if (!url.startsWith('https://') || name.isEmpty || !seen.add(name.toLowerCase())) continue;
        out.add(Station(
          name: name,
          url: url,
          tags: (s['tags'] ?? '').toString().split(',').take(3).join(', '),
          country: (s['countrycode'] ?? '').toString(),
        ));
      }
      return out;
    } catch (e) {
      lastError = e;
    }
  }
  throw Exception('Radyo listesi alınamadı: $lastError');
}

/// Kanal şu an yayın yapıyor mu? (ilk baytları almayı dener)
Future<bool> checkStation(Station s) async {
  final client = http.Client();
  try {
    final req = http.Request('GET', Uri.parse(s.url))..headers.addAll(_ua);
    final res = await client.send(req).timeout(const Duration(seconds: 7));
    if (res.statusCode >= 400) return false;
    await res.stream.first.timeout(const Duration(seconds: 7));
    return true;
  } catch (_) {
    return false;
  } finally {
    client.close();
  }
}

/// Bu telefondaki müzik çalar. Ses düzeyi kişiye özel; biri konuşunca kısılır.
class MusicPlayer {
  final AudioPlayer _player = AudioPlayer(
    handleInterruptions: false,
    handleAudioSessionActivation: false,
  );

  String? _url;
  double _volume = 0.6;
  bool _ducked = false;

  String? get url => _url;

  Stream<PlayerState> get state => _player.playerStateStream;

  Future<void> play(String url) async {
    if (_url == url && _player.playing) return;
    _url = url;
    await _player.stop();
    await _player.setUrl(url);
    await _apply();
    _player.play();
  }

  Future<void> stop() async {
    _url = null;
    await _player.stop();
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _apply();
  }

  Future<void> setDucked(bool d) async {
    if (_ducked == d) return;
    _ducked = d;
    await _apply();
  }

  Future<void> _apply() => _player.setVolume(_ducked ? _volume * 0.2 : _volume);

  Future<void> dispose() => _player.dispose();
}

/// Mola ve acil uyarı sesleri (sesli konuşmayı kesmeden çalar).
class AlertSound {
  AlertSound._();

  static final AudioPlayer _player = AudioPlayer(
    handleInterruptions: false,
    handleAudioSessionActivation: false,
  );

  static Future<void> play(String asset, {bool loop = false}) async {
    try {
      await _player.stop();
      await _player.setAsset(asset);
      await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
      await _player.setVolume(1);
      _player.play();
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {}
  }
}
