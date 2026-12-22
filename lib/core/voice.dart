import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;

/// Konvoydaki telefonlar arasında sesli konuşma.
///
/// Her telefon diğer her telefona doğrudan (eşler arası, WebRTC) bağlanır.
/// Bağlantı kurulumu için gereken mesajlar konvoy kanalından gider.
/// Ses, Android'de bağlı Bluetooth kulaklığa/intercoma kendiliğinden yönlenir.
class VoiceMesh {
  VoiceMesh({required this.myId, required this.signal});

  final String myId;

  /// Bir eşe bağlantı mesajı gönderir: (karşı kimlik, içerik).
  final Future<void> Function(String to, Map<String, dynamic> data) signal;

  MediaStream? _local;
  final Map<String, _Peer> _peers = {};
  Timer? _statsTimer;
  Timer? _retryTimer;
  bool _muted = false;
  bool _disposed = false;

  /// Kim konuşuyor (kimlik → ses düzeyi 0..1). Arayüz bunu dinler.
  final ValueNotifier<Map<String, double>> levels = ValueNotifier(const {});

  /// Bağlı eşler (kimlik → bağlantı durumu metni).
  final ValueNotifier<Map<String, String>> states = ValueNotifier(const {});

  static const _stun = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
    {'urls': 'stun:stun.cloudflare.com:3478'},
  ];

  /// Doğrudan bağlanamayan hatlar için aktarma (TURN) bilgisini veren adres.
  /// server/turn-worker.js Cloudflare'e kurulunca buraya onun adresi yazılır.
  static const turnUrl = String.fromEnvironment('TURN_URL');

  List<Map<String, dynamic>> _ice = _stun;

  Future<void> _loadIce() async {
    if (turnUrl.isEmpty) return;
    try {
      final res = await http.get(Uri.parse(turnUrl)).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return;
      final list = (jsonDecode(res.body) as Map)['iceServers'];
      final servers = list is List ? list : [list];
      _ice = [..._stun, for (final s in servers) (s as Map).cast<String, dynamic>()];
    } catch (e) {
      debugPrint('aktarma sunucusu bilgisi alınamadı: $e');
    }
  }

  /// Bağlantı işlemleri sırayla yapılır; aynı kişiye iki kez bağlanma ve
  /// erken gelen adres bilgisinin kaybolması böylece önlenir.
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) {
        debugPrint('ses bağlantısı hatası: $e');
      });

  Future<void> start() async {
    await _loadIce();
    _local = await navigator.mediaDevices.getUserMedia({
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': false,
    });
    trace?.call('mikrofon hazır');
    _retryTimer = Timer.periodic(const Duration(seconds: 2), (_) => _enqueue(_resend));
    _applyMute();
    _statsTimer = Timer.periodic(const Duration(milliseconds: 400), (_) => _pollLevels());
  }

  bool get muted => _muted;

  set muted(bool v) {
    _muted = v;
    _applyMute();
  }

  void _applyMute() {
    for (final t in _local?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_muted;
    }
  }

  /// Telefona bağlı bir Bluetooth kulaklık/intercom var mı?
  Future<bool?> hasBluetooth() async {
    try {
      final devices = await navigator.mediaDevices.enumerateDevices();
      final outs = devices.where((d) => d.kind == 'audiooutput').toList();
      if (outs.isEmpty) return null;
      return outs.any((d) => '${d.deviceId} ${d.label}'.toLowerCase().contains('bluetooth'));
    } catch (_) {
      return null;
    }
  }

  Future<void> setSpeaker(bool on) async {
    try {
      await Helper.setSpeakerphoneOn(on);
    } catch (_) {}
  }

  /// Konvoyda olan üyeler değiştiğinde çağrılır. Eksik bağlantıları kurar,
  /// ayrılanlarınkini kapatır. Çakışma olmasın diye kimliği küçük olan arar.
  Future<void> syncMembers(Iterable<String> ids) {
    final snapshot = ids.toList();
    return _enqueue(() => _syncMembers(snapshot));
  }

  Future<void> _syncMembers(Iterable<String> ids) async {
    if (_disposed || _local == null) return;
    final wanted = ids.where((id) => id != myId).toSet();
    for (final id in _peers.keys.toList()) {
      if (!wanted.contains(id)) await _close(id);
    }
    for (final id in wanted) {
      final p = _peers[id];
      final age = p == null ? 0 : DateTime.now().difference(p.created).inSeconds;
      final broken = p != null &&
          (p.state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
              p.state == RTCPeerConnectionState.RTCPeerConnectionStateClosed);
      final stuck = p != null &&
          p.state != RTCPeerConnectionState.RTCPeerConnectionStateConnected &&
          age > 20;
      // Yalnızca arayan taraf yeniden dener; karşı taraf yeni teklif gelince eskisini kapatır.
      final stale = myId.compareTo(id) < 0 && ((broken && age > 8) || stuck);
      if (stale) await _close(id);
      if (!_peers.containsKey(id) && myId.compareTo(id) < 0) {
        await _call(id);
      }
    }
  }

  /// Teşhis için olay kaydı (testte doldurulur).
  static void Function(String)? trace;

  // Teklifinden önce ulaşan adres bilgileri: (kimlik/oturum) → adresler.
  final Map<String, List<RTCIceCandidate>> _early = {};

  Future<_Peer> _create(String id, String session) async {
    final pc = await createPeerConnection({'iceServers': _ice, 'sdpSemantics': 'unified-plan'});
    final peer = _Peer(pc, session);
    _peers[id] = peer;
    for (final t in _local!.getAudioTracks()) {
      await pc.addTrack(t, _local!);
    }
    pc.onIceCandidate = (c) {
      if (c.candidate == null) return;
      final cand = {'c': c.candidate, 'm': c.sdpMid, 'i': c.sdpMLineIndex};
      peer.sent.add(cand);
      signal(id, {'k': 'ice', 's': session, ...cand});
    };
    pc.onConnectionState = (s) {
      peer.state = s;
      trace?.call('$id durum ${_stateText(s)}');
      _publishStates();
    };
    _publishStates();
    return peer;
  }

  /// Sunucu bazen mesaj düşürüyor. Bağlanana kadar teklifi, cevabı ve
  /// adresleri 2 saniyede bir yeniden gönderir.
  Future<void> _resend() async {
    if (_disposed) return;
    for (final e in _peers.entries.toList()) {
      final p = e.value;
      if (p.state == RTCPeerConnectionState.RTCPeerConnectionStateConnected ||
          DateTime.now().difference(p.created).inMilliseconds < 1800) continue;
      trace?.call('${e.key} tekrar gönderiliyor');
      if (p.caller && !p.remoteSet) await _sendDescription(e.key, p);
      if (p.sent.isNotEmpty) {
        await signal(e.key, {'k': 'ices', 's': p.session, 'l': p.sent});
      }
    }
  }

  Future<void> _sendDescription(String id, _Peer p) async {
    final d = await p.pc.getLocalDescription();
    if (d == null) return;
    await signal(id, {'k': d.type, 's': p.session, 'sdp': d.sdp, 't': d.type});
  }

  Future<void> _call(String id) async {
    final session = '${DateTime.now().microsecondsSinceEpoch}';
    trace?.call('$id aranıyor');
    final peer = await _create(id, session);
    peer.caller = true;
    final offer = await peer.pc.createOffer({'offerToReceiveAudio': true});
    await peer.pc.setLocalDescription(offer);
    await signal(id, {'k': 'offer', 's': session, 'sdp': offer.sdp, 't': offer.type});
  }

  /// Konvoy kanalından bu telefona gelen bağlantı mesajı.
  Future<void> onSignal(String from, Map<String, dynamic> data) =>
      _enqueue(() => _onSignal(from, data));

  Future<void> _onSignal(String from, Map<String, dynamic> data) async {
    if (_disposed || _local == null || from == myId) return;
    final kind = data['k'];
    final session = '${data['s'] ?? ''}';
    if (kind != 'ice' && kind != 'ices') trace?.call('$from geldi: $kind');
    try {
      if (kind == 'offer') {
        final old = _peers[from];
        if (old != null && old.session == session) {
          // Aynı teklif tekrar geldi: cevabımız ulaşmamış, yeniden gönder.
          if (old.remoteSet) await _sendDescription(from, old);
          return;
        }
        if (old != null) await _close(from);
        final peer = await _create(from, session);
        peer.pending.addAll(_early.remove('$from/$session') ?? const []);
        _early.removeWhere((k, _) => k.startsWith('$from/'));
        await peer.pc.setRemoteDescription(
            RTCSessionDescription(data['sdp'] as String?, data['t'] as String?));
        peer.remoteSet = true;
        await peer.flushCandidates();
        final answer = await peer.pc.createAnswer({'offerToReceiveAudio': true});
        await peer.pc.setLocalDescription(answer);
        await signal(from, {'k': 'answer', 's': session, 'sdp': answer.sdp, 't': answer.type});
      } else if (kind == 'answer') {
        final peer = _peers[from];
        if (peer == null || peer.remoteSet || peer.session != session) return;
        await peer.pc.setRemoteDescription(
            RTCSessionDescription(data['sdp'] as String?, data['t'] as String?));
        peer.remoteSet = true;
        await peer.flushCandidates();
      } else if (kind == 'ices') {
        for (final c in (data['l'] as List? ?? const [])) {
          await _onSignal(from, {'k': 'ice', 's': session, ...(c as Map).cast<String, dynamic>()});
        }
      } else if (kind == 'ice') {
        final peer = _peers[from];
        final cand = RTCIceCandidate(
          data['c'] as String?,
          data['m'] as String?,
          (data['i'] as num?)?.toInt(),
        );
        if (peer == null || peer.session != session) {
          final list = _early.putIfAbsent('$from/$session', () => []);
          if (list.length < 40) list.add(cand);
          return;
        }
        if (peer.remoteSet) {
          await peer.pc.addCandidate(cand);
        } else {
          peer.pending.add(cand);
        }
      }
    } catch (e) {
      debugPrint('ses bağlantısı hatası ($from): $e');
    }
  }

  Future<void> _pollLevels() async {
    if (_disposed) return;
    final out = <String, double>{};
    for (final entry in _peers.entries.toList()) {
      try {
        final reports = await entry.value.pc.getStats();
        double level = 0;
        for (final r in reports) {
          final v = r.values;
          final isAudioIn = (r.type == 'inbound-rtp' && (v['kind'] == 'audio' || v['mediaType'] == 'audio')) ||
              (r.type == 'track' && v['remoteSource'] == true && v['kind'] == 'audio');
          if (!isAudioIn) continue;
          final a = v['audioLevel'];
          if (a is num && a.toDouble() > level) level = a.toDouble();
        }
        out[entry.key] = level;
      } catch (_) {}
    }
    levels.value = out;
  }

  void _publishStates() {
    states.value = {
      for (final e in _peers.entries) e.key: _stateText(e.value.state),
    };
  }

  static String _stateText(RTCPeerConnectionState? s) {
    switch (s) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        return 'bağlı';
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        return 'bağlanamadı';
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        return 'koptu';
      default:
        return 'bağlanıyor';
    }
  }

  Future<void> _close(String id) async {
    final p = _peers.remove(id);
    try {
      await p?.pc.close();
    } catch (_) {}
    _publishStates();
  }

  Future<void> dispose() async {
    _disposed = true;
    _statsTimer?.cancel();
    _retryTimer?.cancel();
    for (final id in _peers.keys.toList()) {
      await _close(id);
    }
    for (final t in _local?.getTracks() ?? const <MediaStreamTrack>[]) {
      await t.stop();
    }
    await _local?.dispose();
    _local = null;
  }
}

class _Peer {
  _Peer(this.pc, this.session);

  final RTCPeerConnection pc;
  final String session;
  final DateTime created = DateTime.now();
  RTCPeerConnectionState? state;
  bool remoteSet = false;
  bool caller = false;
  final List<Map<String, dynamic>> sent = [];
  final List<RTCIceCandidate> pending = [];

  Future<void> flushCandidates() async {
    for (final c in pending) {
      await pc.addCandidate(c);
    }
    pending.clear();
  }
}
