// İnternet gerektiren testler: gerçek servislerle konuşur (GitHub'da çalışır).
import 'dart:async';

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

  test('rota seçenekleri (otoyoldan ve gişeden kaçın)', () async {
    final r = await fetchRoute(
      const [LatLng(38.4370, 27.1430), LatLng(38.3240, 26.3030)],
      options: const RouteOptions(avoidMotorway: true, avoidToll: true),
    );
    print('kaçınan rota: ${(r.distance / 1000).toStringAsFixed(1)} km, uygulanan: "${r.excluded}"');
    expect(r.distance, greaterThan(50000));
  });

  test('harita karoları (CARTO koyu)', () async {
    final res = await http.get(
      Uri.parse('https://a.basemaps.cartocdn.com/dark_all/12/2357/1574.png'),
      headers: {'User-Agent': 'MotoCall/0.2'},
    );
    print('karo: ${res.statusCode}, ${res.bodyBytes.length} bayt, ${res.headers['content-type']}');
    expect(res.statusCode, 200);
    expect(res.headers['content-type'], contains('image'));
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
}
