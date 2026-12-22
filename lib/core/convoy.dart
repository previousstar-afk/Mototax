import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'bus.dart';
import 'music.dart';
import 'profile.dart';
import 'routing.dart';
import 'voice.dart';

class Member {
  Member(this.id, this.name, this.phone);

  final String id;
  String name;
  String phone;
  DateTime seen = DateTime.now();
  LatLng? pos;
  double speed = 0; // m/s
  DateTime? posAt;

  String get letter => name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
}

class ConvoyAlert {
  ConvoyAlert({
    required this.kind,
    required this.fromId,
    required this.name,
    required this.phone,
    required this.at,
    this.pos,
  });

  final String kind; // 'mola' | 'acil'
  final String fromId;
  final String name;
  final String phone;
  final DateTime at;
  final LatLng? pos;

  bool get fromMe => fromId == Profile.me.id;
}

/// Konvoyun bütün canlı durumu: üyeler, konumlar, ses, rota, müzik, uyarılar.
/// Ekranlar bunu dinler (ListenableBuilder).
class Convoy extends ChangeNotifier {
  Convoy._();
  static final Convoy i = Convoy._();

  ConvoyBus? _bus;
  VoiceMesh? voice;
  final MusicPlayer _music = MusicPlayer();
  StreamSubscription? _busSub;
  StreamSubscription<Position>? _posSub;
  Timer? _heartbeat;
  Timer? _sweep;
  Timer? _unduck;

  // Konvoy
  String? code;
  String name = '';
  String leaderId = '';
  bool started = false;
  bool joined = false; // üye olarak katıldık mı (sadece bakmıyoruz)
  final Map<String, Member> members = {};
  String connection = 'kapalı';

  // Ses
  bool muted = false;
  bool speaker = false;
  String? voiceError;

  // Konum
  LatLng? myPos;
  double mySpeed = 0;
  double myHeading = 0;
  String? locationError;
  DateTime? _lastLocSent;

  // Rota
  List<Place> stops = [];
  RouteOptions options = const RouteOptions();
  int routeVersion = 0;
  RouteResult? route;
  bool routing = false;
  String? routeError;

  // Müzik
  Station? station;
  bool musicOn = false;
  bool musicJoined = true;
  double musicVolume = 0.6;
  bool voiceFirst = true;
  bool ducked = false;
  String? musicError;

  // Uyarılar
  final _alerts = StreamController<ConvoyAlert>.broadcast();
  Stream<ConvoyAlert> get alerts => _alerts.stream;
  ConvoyAlert? emergency; // ekranın üstündeki kırmızı şerit
  final Set<String> _seenAlerts = {};

  bool get active => _bus != null;
  bool get amLeader => leaderId == Profile.me.id;
  Member? get leader => members[leaderId];
  List<Member> get others => members.values.where((m) => m.id != Profile.me.id).toList();

  /// Konvoy sırası: lider önce, sonra ada göre.
  List<Member> get ordered {
    final list = members.values.toList()
      ..sort((a, b) {
        if (a.id == leaderId) return -1;
        if (b.id == leaderId) return 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return list;
  }

  // ───────────────────────── kurma / katılma / ayrılma ─────────────────────────

  /// Yeni konvoy kurar; bu telefon lider olur.
  Future<void> create(String convoyName) async {
    await _open(newConvoyCode());
    name = convoyName.trim().isEmpty ? 'Konvoy' : convoyName.trim();
    leaderId = Profile.me.id;
    await _publishMeta();
    await join();
  }

  /// Kodla konvoyu bulur (henüz katılmadan). Bulunamazsa hata verir.
  Future<void> find(String rawCode) async {
    final c = normalizeCode(rawCode);
    if (c.length != 6) throw Exception('Kod 6 rakam olmalı');
    await _open(c);
    // Konvoydakilere "buradayım" de; lider konvoy bilgisini hemen gönderir.
    // (Sunucunun sakladığı bilgiye güvenmiyoruz.)
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    var lastHello = DateTime.fromMillisecondsSinceEpoch(0);
    while (leaderId.isEmpty && DateTime.now().isBefore(deadline)) {
      if (DateTime.now().difference(lastHello).inMilliseconds > 1500) {
        lastHello = DateTime.now();
        await _hello();
      }
      await Future.delayed(const Duration(milliseconds: 200));
    }
    if (leaderId.isEmpty) {
      await leave();
      throw Exception('Bu kodla bir konvoy bulunamadı');
    }
  }

  /// Konvoya üye olarak katılır: görünür olur, ses ve konum başlar.
  Future<void> join() async {
    if (_bus == null || joined) return;
    joined = true;
    members[Profile.me.id] = Member(Profile.me.id, Profile.me.name, Profile.me.phone);
    await _publishPresence();
    await _hello();
    // Kaybolan mesajlara karşı: herkes kendini, lider konvoyun tamamını düzenli yeniler.
    _heartbeat = Timer.periodic(const Duration(seconds: 6), (_) => _answerHello());
    _sweep = Timer.periodic(const Duration(seconds: 10), (_) => _sweepMembers());
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    notifyListeners();
    unawaited(_startLocation());
    unawaited(_startVoice());
  }

  Future<void> _open(String c) async {
    await leave();
    code = c;
    connection = 'bağlanıyor';
    notifyListeners();
    try {
      _bus = await ConvoyBus.connect(code: c, myId: Profile.me.id);
    } catch (e) {
      code = null;
      connection = 'bağlantı yok';
      notifyListeners();
      throw Exception('İnternete bağlanılamadı. Bağlantını kontrol et.');
    }
    connection = 'bağlı';
    _busSub = _bus!.messages.listen(_onMessage);
    notifyListeners();
  }

  /// Konvoydan ayrılır, her şeyi kapatır.
  Future<void> leave() async {
    final bus = _bus;
    if (bus != null && joined) {
      if (amLeader && others.isNotEmpty) {
        // Liderlik bir sonraki kişiye geçsin.
        leaderId = (others..sort((a, b) => a.id.compareTo(b.id))).first.id;
        await _publishMeta();
      }
      // Kalp atışı "ayrıldım"dan sonra gidip bizi listeye geri sokmasın.
      _heartbeat?.cancel();
      joined = false;
      for (var i = 0; i < 3; i++) {
        await bus.publish('m/${Profile.me.id}', null, retain: true);
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }
    _heartbeat?.cancel();
    _sweep?.cancel();
    _unduck?.cancel();
    _locTimer?.cancel();
    await _stopPositions();
    _lastFix = null;
    locationError = null;
    await _busSub?.cancel();
    await voice?.dispose();
    voice = null;
    _earlySignals.clear();
    try {
      await _music.stop();
    } catch (_) {}
    await bus?.close();
    _bus = null;
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    code = null;
    name = '';
    leaderId = '';
    started = false;
    joined = false;
    members.clear();
    connection = 'kapalı';
    muted = false;
    voiceError = null;
    stops = [];
    route = null;
    routeError = null;
    routeVersion = 0;
    station = null;
    musicOn = false;
    musicJoined = true;
    ducked = false;
    emergency = null;
    notifyListeners();
  }

  // ───────────────────────── gelen mesajlar ─────────────────────────

  final List<(String, Map<String, dynamic>)> _earlySignals = [];

  void _onMessage(BusMessage m) {
    final d = m.data;
    switch (m.kind) {
      case 'meta':
        if (d == null) return;
        name = d['n'] as String? ?? name;
        leaderId = d['l'] as String? ?? leaderId;
        started = d['s'] == true;
        break;
      case 'm':
        final id = m.sub;
        if (d == null) {
          if (id != Profile.me.id) members.remove(id);
        } else {
          final ts = (d['ts'] as num?)?.toInt() ?? 0;
          final age = DateTime.now().millisecondsSinceEpoch - ts;
          if (age > const Duration(minutes: 10).inMilliseconds && id != Profile.me.id) return;
          final mem = members.putIfAbsent(id, () => Member(id, '', ''));
          mem
            ..name = d['n'] as String? ?? mem.name
            ..phone = d['p'] as String? ?? mem.phone
            ..seen = DateTime.now();
        }
        _syncVoice();
        break;
      case 'loc':
        final mem = members[m.sub];
        if (mem == null || d == null) return;
        mem
          ..pos = LatLng((d['la'] as num).toDouble(), (d['lo'] as num).toDouble())
          ..speed = (d['s'] as num?)?.toDouble() ?? 0
          ..posAt = DateTime.now()
          ..seen = DateTime.now();
        break;
      case 'sig':
        if (d == null) return;
        final from = d['f'] as String?;
        if (from == null) return;
        final v = voice;
        if (v != null) {
          v.onSignal(from, d);
        } else {
          // Mikrofon izni beklenirken gelen bağlantı isteği kaybolmasın.
          _earlySignals.add((from, d));
          if (_earlySignals.length > 300) _earlySignals.removeAt(0);
        }
        return;
      case 'route':
        if (d == null) {
          stops = [];
          route = null;
        } else {
          final v = (d['v'] as num?)?.toInt() ?? 0;
          if (v != routeVersion) {
            routeVersion = v;
            stops = [
              for (final s in (d['st'] as List? ?? const []))
                Place.fromJson((s as Map).cast<String, dynamic>()),
            ];
            options = RouteOptions.fromJson((d['o'] as Map?)?.cast<String, dynamic>());
            unawaited(_computeRoute());
          }
        }
        break;
      case 'music':
        final before = '$musicOn ${station?.url}';
        musicOn = d?['on'] == true;
        final s = d?['s'];
        station = s is Map ? Station.fromJson(s.cast<String, dynamic>()) : null;
        // Lider bilgiyi düzenli yeniler; değişmediyse çalanı bozma.
        if (before != '$musicOn ${station?.url}') unawaited(_applyMusic());
        break;
      case 'hello':
        final from = d?['id'];
        if (from == null || from == Profile.me.id) return;
        unawaited(_answerHello());
        return;
      case 'alert':
        if (d == null) return;
        final key = '${d['id']}-${d['ts']}';
        if (!_seenAlerts.add(key)) return;
        final la = d['la'], lo = d['lo'];
        final alert = ConvoyAlert(
          kind: d['k'] as String? ?? 'mola',
          fromId: d['id'] as String? ?? '',
          name: d['n'] as String? ?? '',
          phone: d['p'] as String? ?? '',
          at: DateTime.now(),
          pos: la is num && lo is num ? LatLng(la.toDouble(), lo.toDouble()) : null,
        );
        _alerts.add(alert);
        return;
    }
    notifyListeners();
  }

  void _sweepMembers() {
    final now = DateTime.now();
    final gone = members.values
        .where((m) => m.id != Profile.me.id && now.difference(m.seen).inSeconds > 30)
        .map((m) => m.id)
        .toList();
    if (gone.isEmpty) {
      _syncVoice(); // takılan ses bağlantılarını yenile
      return;
    }
    for (final id in gone) {
      members.remove(id);
    }
    _syncVoice();
    notifyListeners();
  }

  // ───────────────────────── yayınlar ─────────────────────────

  Future<void> _publishMeta() =>
      _bus?.publish('meta', {'n': name, 'l': leaderId, 's': started}, retain: true) ??
      Future<void>.value();

  Future<void> _publishPresence() => _bus?.publish(
        'm/${Profile.me.id}',
        {'n': Profile.me.name, 'p': Profile.me.phone, 'ts': DateTime.now().millisecondsSinceEpoch},
        retain: true,
      ) ??
      Future<void>.value();

  Future<void> _hello() =>
      _bus?.publish('hello', {'id': Profile.me.id, 'ts': DateTime.now().millisecondsSinceEpoch}) ??
      Future<void>.value();

  /// Yeni gelen biri "buradayım" dediğinde: herkes kendini, lider de konvoyu yeniden gönderir.
  Future<void> _answerHello() async {
    if (!joined) return;
    await _publishPresence();
    await _publishLocation(); // dururken de görünelim, yeni gelen de görsün
    if (!amLeader) return;
    await _publishMeta();
    if (stops.length >= 2) await _publishRoute();
    if (station != null) await _publishMusic();
  }

  Future<void> _publishRoute() =>
      _bus?.publish(
        'route',
        {
          'v': routeVersion,
          'st': [for (final s in stops) s.toJson()],
          'o': options.toJson(),
        },
        retain: true,
      ) ??
      Future<void>.value();

  Future<void> _publishMusic() =>
      _bus?.publish('music', {'on': musicOn, 's': station?.toJson()}, retain: true) ??
      Future<void>.value();

  /// Lider "yola çık" dediğinde herkesin ekranı sürüşe geçer.
  Future<void> start() async {
    started = true;
    notifyListeners();
    if (amLeader) await _publishMeta();
  }

  Future<void> rename(String newName) async {
    if (!amLeader) return;
    name = newName.trim();
    notifyListeners();
    await _publishMeta();
  }

  // ───────────────────────── ses ─────────────────────────

  Future<void> _startVoice() async {
    // İzin penceresi sadece telefonlarda var (Linux'taki testte yok).
    if (Platform.isAndroid || Platform.isIOS) {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        voiceError = 'Mikrofon izni verilmedi. Ayarlardan izin ver.';
        notifyListeners();
        return;
      }
      try {
        await Permission.bluetoothConnect.request();
      } catch (_) {}
    }
    try {
      final v = VoiceMesh(
        myId: Profile.me.id,
        signal: (to, data) =>
            _bus?.publish('sig/$to', {...data, 'f': Profile.me.id}) ?? Future.value(),
      );
      await v.start();
      v.muted = muted;
      // Kask/intercom bağlı değilse ses telefonun kulağa tutulan küçük hoparlöründen
      // çıkıp duyulmuyor; o zaman ana hoparlörü aç.
      final bt = await v.hasBluetooth();
      if (bt == false) {
        speaker = true;
        await v.setSpeaker(true);
      }
      v.levels.addListener(_onLevels);
      v.states.addListener(notifyListeners);
      voice = v;
      voiceError = null;
      for (final (from, d) in _earlySignals) {
        unawaited(v.onSignal(from, d));
      }
      _earlySignals.clear();
      _syncVoice();
    } catch (e) {
      voiceError = 'Ses başlatılamadı: $e';
    }
    notifyListeners();
  }

  void _syncVoice() {
    final ids = members.keys.toList();
    voice?.syncMembers(ids);
  }

  void toggleMute() {
    muted = !muted;
    voice?.muted = muted;
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    speaker = !speaker;
    notifyListeners();
    await voice?.setSpeaker(speaker);
  }

  /// Kim konuşuyor?
  bool isSpeaking(String id) => (voice?.levels.value[id] ?? 0) > 0.04;

  String voiceState(String id) {
    if (id == Profile.me.id) return voice == null ? 'ses kapalı' : 'sen';
    return voice?.states.value[id] ?? 'bağlanıyor';
  }

  Set<String> _speaking = {};

  void _onLevels() {
    final now = {
      for (final e in (voice?.levels.value ?? const <String, double>{}).entries)
        if (e.value > 0.04) e.key,
    };
    final changed = now.length != _speaking.length || !now.containsAll(_speaking);
    _speaking = now;
    final anyone = now.isNotEmpty;
    if (anyone && voiceFirst) {
      _unduck?.cancel();
      _unduck = null;
      if (!ducked) {
        ducked = true;
        _music.setDucked(true);
        notifyListeners();
      }
    } else if (ducked && _unduck == null) {
      _unduck = Timer(const Duration(milliseconds: 1500), () {
        _unduck = null;
        ducked = false;
        _music.setDucked(false);
        notifyListeners();
      });
    }
    if (changed) notifyListeners();
  }

  // ───────────────────────── konum ─────────────────────────

  Timer? _locTimer;
  bool _locBusy = false;
  DateTime? _lastFix;

  @visibleForTesting
  Future<void> startLocationForTest() => _startLocation();

  Future<void> _startLocation() async {
    try {
      if (await Geolocator.checkPermission() == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } catch (_) {}
    await _checkLocation();
    // Konum sonradan açılır ya da izin sonradan verilirse kendiliğinden başlasın.
    _locTimer?.cancel();
    _locTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkLocation());
  }

  void _setLocationError(String? e) {
    if (locationError == e) return;
    locationError = e;
    notifyListeners();
  }

  Future<void> _stopPositions() async {
    final s = _posSub;
    _posSub = null;
    await s?.cancel();
  }

  Future<void> _checkLocation() async {
    if (_locBusy) return;
    _locBusy = true;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await _stopPositions();
        _setLocationError('Telefonun konumu kapalı. Açınca kendiliğinden başlar.');
        return;
      }
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        await _stopPositions();
        _setLocationError('Konum izni verilmedi. Ayarlardan izin ver.');
        return;
      }
      _setLocationError(null);
      _posSub ??= Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 3,
        ),
      ).listen(_onPosition, onError: (_) => _stopPositions(), onDone: () => _posSub = null);
      // Dururken akıştan konum gelmeyebilir; uzun süre gelmediyse bir kez sor.
      final last = _lastFix;
      if (last == null || DateTime.now().difference(last).inSeconds > 15) {
        final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        ).timeout(const Duration(seconds: 10));
        _onPosition(p);
      }
    } catch (_) {
      // GPS henüz bulamadı; birkaç saniye sonra yeniden denenir.
    } finally {
      _locBusy = false;
    }
  }

  /// Uyarıdaki düğme: duruma göre konum ayarını ya da uygulama iznini açar.
  Future<void> fixLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
      } else if (await Geolocator.requestPermission() == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      }
    } catch (_) {}
    await _checkLocation();
  }

  void _onPosition(Position p) {
    _lastFix = DateTime.now();
    myPos = LatLng(p.latitude, p.longitude);
    mySpeed = p.speed < 0 ? 0 : p.speed;
    if (p.heading >= 0) myHeading = p.heading;
    locationError = null;
    final me = members[Profile.me.id];
    if (me != null) {
      me
        ..pos = myPos
        ..speed = mySpeed
        ..posAt = DateTime.now();
    }
    final now = DateTime.now();
    if (_lastLocSent == null || now.difference(_lastLocSent!).inMilliseconds > 2500) {
      _lastLocSent = now;
      _publishLocation();
    }
    notifyListeners();
  }

  Future<void> _publishLocation() async {
    final p = myPos;
    if (p == null) return;
    await _bus?.publish('loc/${Profile.me.id}', {
      'la': double.parse(p.latitude.toStringAsFixed(6)),
      'lo': double.parse(p.longitude.toStringAsFixed(6)),
      's': double.parse(mySpeed.toStringAsFixed(1)),
    });
  }

  /// Rota ekranı için anlık konum (izin isteyerek).
  Future<LatLng?> currentPosition() async {
    if (myPos != null) return myPos;
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 12));
      myPos = LatLng(p.latitude, p.longitude);
      return myPos;
    } catch (_) {
      return null;
    }
  }

  // ───────────────────────── rota ─────────────────────────

  /// Lider rotayı konvoya gönderir (herkes aynı rotayı görür).
  Future<void> shareRoute(List<Place> newStops, RouteOptions newOptions) async {
    if (!amLeader) return;
    stops = List.of(newStops);
    options = newOptions;
    routeVersion = DateTime.now().millisecondsSinceEpoch;
    route = null;
    notifyListeners();
    await _publishRoute();
    await _computeRoute();
  }

  Future<void> clearRoute() async {
    if (!amLeader) return;
    stops = [];
    route = null;
    routeVersion = 0;
    notifyListeners();
    await _bus?.publish('route', null, retain: true);
  }

  Future<void> _computeRoute() async {
    if (stops.length < 2) {
      route = null;
      notifyListeners();
      return;
    }
    final version = routeVersion;
    routing = true;
    routeError = null;
    notifyListeners();
    try {
      final r = await fetchRoute([for (final s in stops) s.point], options: options);
      if (version == routeVersion) route = r;
    } catch (e) {
      if (version == routeVersion) routeError = 'Rota hesaplanamadı: $e';
    }
    routing = false;
    notifyListeners();
  }

  // ───────────────────────── müzik ─────────────────────────

  Future<void> shareMusic(Station s) async {
    if (!amLeader) return;
    station = s;
    musicOn = true;
    notifyListeners();
    await _publishMusic();
    await _applyMusic();
  }

  Future<void> stopSharingMusic() async {
    if (!amLeader) return;
    musicOn = false;
    notifyListeners();
    await _publishMusic();
    await _applyMusic();
  }

  Future<void> setMusicJoined(bool v) async {
    musicJoined = v;
    notifyListeners();
    await _applyMusic();
  }

  Future<void> setMusicVolume(double v) async {
    musicVolume = v.clamp(0.0, 1.0);
    notifyListeners();
    await _music.setVolume(musicVolume);
  }

  void toggleVoiceFirst() {
    voiceFirst = !voiceFirst;
    if (!voiceFirst && ducked) {
      ducked = false;
      _music.setDucked(false);
    }
    notifyListeners();
  }

  Stream get musicState => _music.state;

  Future<void> _applyMusic() async {
    try {
      final url = station?.url;
      if (musicOn && musicJoined && joined && url != null && url.isNotEmpty) {
        await _music.setVolume(musicVolume);
        await _music.play(url);
      } else {
        await _music.stop();
      }
      musicError = null;
    } catch (e) {
      final detail = e.toString().replaceFirst('Exception: ', '');
      musicError = 'Bu kanal şu an çalmıyor, başka bir kanal seç. '
          '(${detail.length > 90 ? detail.substring(0, 90) : detail})';
      if (amLeader && musicOn) {
        // Liderde çalmayan kanalı ekibe göndermeyelim.
        musicOn = false;
        unawaited(_publishMusic());
      }
    }
    notifyListeners();
  }

  // ───────────────────────── uyarılar ─────────────────────────

  Future<void> sendAlert(String kind) async {
    final bus = _bus;
    if (bus == null) return;
    final data = {
      'k': kind,
      'id': Profile.me.id,
      'n': Profile.me.name,
      'p': Profile.me.phone,
      if (myPos != null) 'la': myPos!.latitude,
      if (myPos != null) 'lo': myPos!.longitude,
      'ts': DateTime.now().millisecondsSinceEpoch,
    };
    // Uyarı kaybolmasın: birkaç kez gönderilir, alan telefon tekrarları göstermez.
    for (var i = 0; i < 4; i++) {
      await bus.publish('alert', data);
      await Future.delayed(const Duration(milliseconds: 1200));
    }
  }

  void showEmergencyBanner(ConvoyAlert a) {
    emergency = a;
    notifyListeners();
  }

  void clearEmergencyBanner() {
    emergency = null;
    notifyListeners();
  }
}
