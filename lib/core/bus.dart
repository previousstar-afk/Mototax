import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// Konvoyun haberleşme kanalı.
///
/// Telefonlar ücretsiz, herkese açık bir MQTT sunucusu üzerinden haberleşir.
/// Her mesaj konvoy koduyla AES-GCM ile şifrelenir; kodu bilmeyen içerikleri okuyamaz.
/// Konu adı da koddan türetilir, kodun kendisi sunucuya gönderilmez.
class ConvoyBus {
  ConvoyBus._(this.code, this._key, this.base, this._client, this.myId);

  final String code;
  final String myId;
  final String base;
  final SecretKey _key;
  final MqttServerClient _client;
  final _algo = AesGcm.with256bits();
  // Tek dinleyicili akış: dinleyici bağlanana kadar gelen (ör. saklı) mesajlar kaybolmaz.
  final _incoming = StreamController<BusMessage>();
  StreamSubscription? _sub;
  bool _closed = false;

  static const host = 'broker.emqx.io';
  static const port = 8883;

  /// Gelen (çözülmüş) mesajlar.
  Stream<BusMessage> get messages => _incoming.stream;

  bool get connected =>
      _client.connectionStatus?.state == MqttConnectionState.connected;

  /// Konvoy kanalına bağlanır.
  static Future<ConvoyBus> connect(
      {required String code, required String myId, bool webSocketOnly = false}) async {
    final digest = await Sha256().hash(utf8.encode('motocall-v1|$code'));
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final base = 'motocall/v1/${hex.substring(0, 20)}';
    final keyHash = await Sha256().hash(utf8.encode('motocall-key|$code|${hex.substring(20)}'));
    final key = SecretKey(keyHash.bytes);

    final clientId = 'mc_${myId}_${DateTime.now().millisecondsSinceEpoch % 100000}';
    // Önce şifreli TCP (8883); bazı ağlar bu portu kapatıyor, o zaman şifreli WebSocket (8084).
    MqttServerClient? client;
    Object? lastError;
    for (final ws in webSocketOnly ? [true] : [false, true]) {
      final c = ws
          ? (MqttServerClient.withPort('wss://$host/mqtt', clientId, 8084)
            ..useWebSocket = true
            ..secure = false
            ..websocketProtocols = MqttClientConstants.protocolsSingleDefault)
          : (MqttServerClient.withPort(host, clientId, port)..secure = true);
      c
        ..keepAlivePeriod = 20
        ..autoReconnect = true
        ..resubscribeOnAutoReconnect = true
        ..connectTimeoutPeriod = 8000
        ..logging(on: false);
      c.setProtocolV311();
      c.connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
          .withWillTopic('$base/m/$myId')
          .withWillMessage('bye')
          .withWillRetain()
          .withWillQos(MqttQos.atLeastOnce);
      try {
        await c.connect();
        if (c.connectionStatus?.state == MqttConnectionState.connected) {
          client = c;
          break;
        }
        c.disconnect();
      } catch (e) {
        lastError = e;
        try {
          c.disconnect();
        } catch (_) {}
      }
    }
    if (client == null) throw Exception('Sunucuya bağlanılamadı: $lastError');

    final bus = ConvoyBus._(code, key, base, client, myId);
    bus._listen();
    for (final t in ['m/+', 'meta', 'route', 'music', 'alert', 'hello', 'loc/+', 'sig/$myId']) {
      client.subscribe('$base/$t', MqttQos.atLeastOnce);
    }
    return bus;
  }

  /// Mesajlar geliş sırasıyla işlensin diye zincir (sesli bağlantı kurulumu sıraya dikkat eder).
  Future<void> _chain = Future.value();

  void _listen() {
    _sub = _client.updates?.listen((events) {
      for (final e in events) {
        final msg = e.payload;
        if (msg is! MqttPublishMessage) continue;
        if (!e.topic.startsWith('$base/')) continue;
        final text = MqttPublishPayload.bytesToStringAsString(msg.payload.message);
        final topic = e.topic.substring(base.length + 1);
        _chain = _chain.then((_) async {
          final data = await _decode(text);
          if (!_closed) _incoming.add(BusMessage(topic, data));
        });
      }
    });
  }

  Future<Map<String, dynamic>?> _decode(String text) async {
    if (text.isEmpty || text == 'bye') return null;
    try {
      final box = SecretBox.fromConcatenation(
        base64.decode(text),
        nonceLength: 12,
        macLength: 16,
      );
      final clear = await _algo.decrypt(box, secretKey: _key);
      final json = jsonDecode(utf8.decode(clear));
      return json is Map<String, dynamic> ? json : null;
    } catch (_) {
      return null; // başka anahtarla şifrelenmiş ya da bozuk mesaj
    }
  }

  Future<String> _encode(Map<String, dynamic> data) async {
    final box = await _algo.encrypt(utf8.encode(jsonEncode(data)), secretKey: _key);
    return base64.encode(box.concatenation());
  }

  /// [topic] konvoy altındaki konu ("meta", "loc/abc" ...). [data] null ise
  /// saklanan (retained) mesaj silinir.
  Future<void> publish(String topic, Map<String, dynamic>? data,
      {bool retain = false}) async {
    if (_closed) return;
    final builder = MqttClientPayloadBuilder();
    if (data != null) builder.addString(await _encode(data));
    if (!connected) return;
    _client.publishMessage(
      '$base/$topic',
      MqttQos.atLeastOnce,
      builder.payload!,
      retain: retain,
    );
  }

  Future<void> close() async {
    _closed = true;
    await _sub?.cancel();
    try {
      _client.disconnect();
    } catch (_) {}
    unawaited(_incoming.close());
  }
}

class BusMessage {
  BusMessage(this.topic, this.data);

  /// "m/<id>", "meta", "route", "music", "alert", "hello", "loc/<id>", "sig/<id>"
  final String topic;

  /// Çözülmüş içerik; üye ayrıldıysa ya da saklanan mesaj silindiyse null.
  final Map<String, dynamic>? data;

  String get kind => topic.split('/').first;
  String get sub => topic.contains('/') ? topic.substring(topic.indexOf('/') + 1) : '';
}
