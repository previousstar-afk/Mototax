// İnternet gerektiren testler: gerçek servislerle konuşur (GitHub'da çalışır).
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:motocall/core/bus.dart';
import 'package:motocall/core/music.dart';
import 'package:motocall/core/routing.dart';

void main() {
  test('adres arama (Photon)', () async {
    final r = await searchPlaces('Çeşme Marina', near: const LatLng(38.4, 26.9));
    print('arama: ${r.take(3).map((p) => '${p.name} | ${p.detail}').join(' ;; ')}');
    expect(r, isNotEmpty);
  });

  test('haritadan seçilen noktanın adı (Nominatim)', () async {
    final p = await placeAt(const LatLng(38.4192, 27.1287));
    print('nokta: ${p.name} | ${p.detail}');
    expect(p.name, isNotEmpty);
  });

  test('rota (OSRM) İzmir → Urla → Çeşme', () async {
    final r = await fetchRoute(const [
      LatLng(38.4370, 27.1430),
      LatLng(38.3240, 26.7660),
      LatLng(38.3240, 26.3030),
    ]);
    print('rota: ${(r.distance / 1000).toStringAsFixed(1)} km, ${(r.duration / 60).round()} dk, '
        '${r.points.length} nokta, ${r.steps.length} adım');
    print('ilk adımlar: ${r.steps.take(6).map((s) => s.text).join(' | ')}');
    expect(r.distance, greaterThan(50000));
    expect(r.steps.last.type, 'arrive');
  });

  test('rota seçenekleri gerçekten uygulanıyor (otoyol ve gişe)', () async {
    const pts = [LatLng(38.4370, 27.1430), LatLng(38.3240, 26.3030)];
    // Ücretli/otoyol yollar "O-32" gibi adlandırılır.
    bool motorway(RouteResult r) => r.steps.any((s) => RegExp(r'\bO-?\d').hasMatch(s.road));
    final normal = await fetchRoute(pts);
    final r = await fetchRoute(pts,
        options: const RouteOptions(avoidMotorway: true, avoidToll: true));
    print('normal ${(normal.distance / 1000).round()} km otoyol=${motorway(normal)}; '
        'kaçınan ${(r.distance / 1000).round()} km ${(r.duration / 60).round()} dk '
        'otoyol=${motorway(r)} uygulanan="${r.excluded}" ${r.steps.length} adım: '
        '${r.steps.take(8).map((s) => s.text).join(' | ')}');
    expect(motorway(normal), isTrue);
    expect(r.excluded, 'motorway,toll');
    expect(motorway(r), isFalse);
    expect(r.steps.last.type, 'arrive');
    expect(r.cumulative.last, closeTo(r.distance, r.distance * 0.02));
  });

  test('ücretli otoyolsuz seçeneği ana yolu yasaklamaz (İnegöl → Bursa)', () async {
    final r = await fetchRoute(const [LatLng(40.0895, 29.510), LatLng(40.186, 29.061)],
        options: const RouteOptions(avoidToll: true));
    print('İnegöl-Bursa: ${(r.distance / 1000).round()} km ${(r.duration / 60).round()} dk '
        'uygulanan="${r.excluded}"');
    expect(r.excluded, 'toll');
    expect(r.duration / 60, lessThan(65));
  });

  test('harita karoları gerçekten farklı yerleri gösteriyor', () async {
    final seen = <String>{};
    for (final x in [4714, 4715, 4716]) {
      final res = await http.get(
        Uri.parse('https://tile.openstreetmap.org/13/$x/3155.png'),
        headers: {'User-Agent': 'flutter_map (com.motocall.motocall)'},
      );
      expect(res.statusCode, 200);
      seen.add(res.bodyBytes.join(','));
    }
    print('farklı karo sayısı: ${seen.length} / 3');
    expect(seen.length, 3); // hepsi aynıysa harita değil uyarı resmidir
  });

  test('radyo listesi', () async {
    final s = await searchStations('');
    print('radyo: ${s.take(5).map((x) => x.name).join(', ')}');
    expect(s, isNotEmpty);
    expect(s.first.url.startsWith('https://'), isTrue);
  });

  test('konvoy kanalı: iki telefon şifreli mesajlaşır, yanlış kod okuyamaz', () async {
    const code = 'TST7Q9';
    final a = await ConvoyBus.connect(code: code, myId: 'aaaa');
    final b = await ConvoyBus.connect(code: code, myId: 'bbbb');
    final other = await ConvoyBus.connect(code: 'ZZZZ99', myId: 'cccc');
    final got = Completer<BusMessage>();
    final sub = b.messages.listen((m) {
      if (m.kind == 'sig' && !got.isCompleted) got.complete(m);
    });
    var leaked = false;
    final sub2 = other.messages.listen((m) {
      if (m.kind == 'sig') leaked = true;
    });
    await Future.delayed(const Duration(seconds: 1));
    await a.publish('sig/bbbb', {'k': 'merhaba', 'f': 'aaaa'});
    final m = await got.future.timeout(const Duration(seconds: 10));
    print('mesaj geldi: ${m.data}');
    expect(m.data?['k'], 'merhaba');
    await Future.delayed(const Duration(seconds: 1));
    expect(leaked, isFalse);
    await sub.cancel();
    await sub2.cancel();
    await a.close();
    await b.close();
    await other.close();
  });

  test('konvoy bulma: sunucu saklı bilgiyi tutuyor mu + "buradayım" cevabı', () async {
    const code = 'HLQ7W2';
    final leader = await ConvoyBus.connect(code: code, myId: 'lead1');
    // Lider "buradayım" diyen olursa konvoy bilgisini gönderir.
    final lsub = leader.messages.listen((m) {
      if (m.kind == 'hello') leader.publish('meta', {'n': 'Test', 'l': 'lead1'}, retain: true);
    });
    await leader.publish('meta', {'n': 'Test', 'l': 'lead1'}, retain: true);
    await Future.delayed(const Duration(seconds: 2));

    // 1) Sadece saklı bilgiyle
    final j1 = await ConvoyBus.connect(code: code, myId: 'join1');
    final retained = Completer<bool>();
    final s1 = j1.messages.listen((m) {
      if (m.kind == 'meta' && m.data?['l'] == 'lead1' && !retained.isCompleted) retained.complete(true);
    });
    final gotRetained = await retained.future.timeout(const Duration(seconds: 5), onTimeout: () => false);
    print('saklı bilgi geldi mi: $gotRetained');
    await s1.cancel();
    await j1.close();

    // 2) "Buradayım" deyince (WebSocket ile bağlanarak)
    final j2 = await ConvoyBus.connect(code: code, myId: 'join2', webSocketOnly: true);
    final answered = Completer<bool>();
    final s2 = j2.messages.listen((m) {
      if (m.kind == 'meta' && m.data?['l'] == 'lead1' && !answered.isCompleted) answered.complete(true);
    });
    await Future.delayed(const Duration(milliseconds: 500));
    await j2.publish('hello', {'id': 'join2'});
    final gotAnswer = await answered.future.timeout(const Duration(seconds: 8), onTimeout: () => false);
    print('buradayım cevabı geldi mi (WebSocket): $gotAnswer');
    expect(gotAnswer, isTrue);
    await s2.cancel();
    await lsub.cancel();
    await j2.close();
    await leader.close();
  });

  test('radyo yayınları açılıyor mu', () async {
    final list = await searchStations('');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    var ok = 0;
    for (final s in list.take(10)) {
      var url = Uri.parse(s.url);
      var note = '';
      try {
        for (var hop = 0; hop < 5; hop++) {
          final req = await client.getUrl(url)..followRedirects = false;
          req.headers.set('User-Agent', 'MotoCall/0.2');
          final res = await req.close().timeout(const Duration(seconds: 8));
          if (res.isRedirect) {
            final loc = res.headers.value('location') ?? '';
            url = url.resolve(loc);
            note += ' → ${url.scheme}';
            await res.drain<void>().catchError((_) {});
            continue;
          }
          final ct = res.headers.contentType?.mimeType ?? '?';
          final first = await res.first.timeout(const Duration(seconds: 8));
          print('${s.name}: ${res.statusCode} $ct ${first.length}B$note');
          if (res.statusCode == 200) ok++;
          break;
        }
      } catch (e) {
        print('${s.name}: HATA $e$note');
      }
    }
    client.close(force: true);
    print('açılan yayın: $ok / 10');
    expect(ok, greaterThan(3));
  });
}
