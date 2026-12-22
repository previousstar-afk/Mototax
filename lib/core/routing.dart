import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Ücretsiz, açık servisler:
///  - Adres arama: Photon (OpenStreetMap verisi)
///  - Haritadan seçilen noktanın adı: Nominatim (OpenStreetMap)
///  - Rota ve dönüşler: OSRM
/// Bunlar deneme için yeterli; mağazaya çıkarken ücretli/kendi sunucumuza geçilmeli.
const _userAgent = 'MotoCall/0.2 (github.com/previousstar-afk/Mototax)';
final _headers = {'User-Agent': _userAgent, 'Accept-Language': 'tr'};

class Place {
  Place({required this.name, required this.point, this.detail = ''});

  final String name;
  final String detail;
  final LatLng point;

  Map<String, dynamic> toJson() =>
      {'n': name, 'd': detail, 'la': point.latitude, 'lo': point.longitude};

  static Place fromJson(Map<String, dynamic> j) => Place(
        name: j['n'] as String? ?? '',
        detail: j['d'] as String? ?? '',
        point: LatLng((j['la'] as num).toDouble(), (j['lo'] as num).toDouble()),
      );
}

/// Adres / yer arama. [near] verilirse yakındaki sonuçlar öne çıkar.
Future<List<Place>> searchPlaces(String query, {LatLng? near}) async {
  final q = query.trim();
  if (q.length < 2) return [];
  final params = <String, String>{'q': q, 'limit': '8'};
  if (near != null) {
    params['lat'] = near.latitude.toStringAsFixed(5);
    params['lon'] = near.longitude.toStringAsFixed(5);
  }
  final uri = Uri.https('photon.komoot.io', '/api/', params);
  final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) throw Exception('Arama yapılamadı (${res.statusCode})');
  final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  final out = <Place>[];
  for (final f in (data['features'] as List? ?? const [])) {
    final props = (f['properties'] as Map?) ?? const {};
    final coords = (f['geometry']?['coordinates'] as List?) ?? const [];
    if (coords.length < 2) continue;
    final name = (props['name'] ?? props['street'] ?? props['city'] ?? '').toString();
    final parts = <String>[
      if (props['street'] != null && props['street'] != name)
        '${props['street']}${props['housenumber'] != null ? ' ${props['housenumber']}' : ''}',
      if (props['district'] != null) props['district'].toString(),
      if (props['city'] != null && props['city'] != name) props['city'].toString(),
      if (props['state'] != null && props['state'] != props['city']) props['state'].toString(),
    ];
    out.add(Place(
      name: name.isEmpty ? parts.join(', ') : name,
      detail: parts.join(', '),
      point: LatLng((coords[1] as num).toDouble(), (coords[0] as num).toDouble()),
    ));
  }
  return out;
}

/// Haritada seçilen noktanın adı.
Future<Place> placeAt(LatLng p) async {
  final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
    'lat': p.latitude.toStringAsFixed(6),
    'lon': p.longitude.toStringAsFixed(6),
    'format': 'jsonv2',
    'zoom': '17',
    'accept-language': 'tr',
  });
  try {
    final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final addr = (j['address'] as Map?) ?? const {};
      final name = (j['name'] as String?)?.trim();
      final road = addr['road']?.toString();
      final town = (addr['town'] ?? addr['city'] ?? addr['village'] ?? addr['county'])?.toString();
      final title = (name != null && name.isNotEmpty) ? name : (road ?? town ?? 'Seçilen nokta');
      final detail = [if (road != null && road != title) road, if (town != null) town].join(', ');
      return Place(name: title, detail: detail, point: p);
    }
  } catch (_) {}
  return Place(
    name: 'Seçilen nokta',
    detail: '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
    point: p,
  );
}

class RouteOptions {
  const RouteOptions({this.avoidMotorway = false, this.avoidToll = false, this.avoidFerry = false});

  final bool avoidMotorway;
  final bool avoidToll;
  final bool avoidFerry;

  Map<String, dynamic> toJson() => {'mw': avoidMotorway, 'tl': avoidToll, 'fr': avoidFerry};

  static RouteOptions fromJson(Map<String, dynamic>? j) => RouteOptions(
        avoidMotorway: j?['mw'] == true,
        avoidToll: j?['tl'] == true,
        avoidFerry: j?['fr'] == true,
      );

  String get exclude => [
        if (avoidMotorway) 'motorway',
        if (avoidToll) 'toll',
        if (avoidFerry) 'ferry',
      ].join(',');
}

class RouteStep {
  RouteStep({
    required this.type,
    required this.modifier,
    required this.road,
    required this.at,
    required this.along,
    this.exit,
  });

  final String type; // turn, depart, arrive, roundabout, fork, merge...
  final String modifier; // left, right, slight left, straight, uturn...
  final String road;
  final LatLng at;
  final double along; // rotanın başından bu dönüşe kadar metre
  final int? exit;

  /// "Sağa dön · D300" gibi kısa Türkçe tarif.
  String get text => turkishInstruction(this);
}

class RouteResult {
  RouteResult({
    this.excluded = '',
    required this.points,
    required this.cumulative,
    required this.steps,
    required this.distance,
    required this.duration,
  });

  final List<LatLng> points;
  final List<double> cumulative; // her noktaya kadar metre
  final List<RouteStep> steps;
  final double distance; // metre
  final double duration; // saniye
  final String excluded; // uygulanan kaçınmalar: "motorway,toll" gibi

  double get speed => duration > 0 ? distance / duration : 13.9;
}

const _dist = Distance();

/// Noktalar arasında (sırayla) motor rotası hesaplar.
/// Kaçınma seçeneği varsa bunu destekleyen Valhalla'yı kullanır; ona ulaşılamazsa
/// normal rotayı verir ve [RouteResult.excluded] boş kalır (ekranda uyarı çıkar).
Future<RouteResult> fetchRoute(List<LatLng> waypoints,
    {RouteOptions options = const RouteOptions()}) async {
  if (waypoints.length < 2) throw Exception('En az iki nokta gerekli');
  if (options.exclude.isNotEmpty) {
    try {
      return await _fetchAvoiding(waypoints, options);
    } catch (_) {}
  }
  return _fetchOnce(waypoints);
}

Future<RouteResult> _fetchAvoiding(List<LatLng> waypoints, RouteOptions o) async {
  final res = await http
      .post(
        Uri.https('valhalla1.openstreetmap.de', '/route'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'locations': [
            for (final p in waypoints) {'lat': p.latitude, 'lon': p.longitude, 'type': 'break'},
          ],
          'costing': 'motorcycle',
          'costing_options': {
            'motorcycle': {
              // 0: D-yollarından (ana yol) da kaçar, köy yollarına girer: "Sakin yollar".
              'use_highways': o.avoidMotorway ? 0.0 : 0.5,
              // Ücretli yollar tamamen yasak; ücretsiz ana yollar serbest.
              if (o.avoidToll) 'exclude_tolls': true,
              'use_ferry': o.avoidFerry ? 0.0 : 0.5,
            },
          },
          'format': 'osrm',
          'shape_format': 'geojson',
        }),
      )
      .timeout(const Duration(seconds: 15));
  final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (res.statusCode != 200 || j['code'] != 'Ok') throw Exception('Rota bulunamadı');
  return _parse(j, o.exclude);
}

/// Sıkıştırılmış çizgi (polyline6) ya da GeoJSON → noktalar.
List<LatLng> _geometry(dynamic g) {
  if (g is Map) {
    return [
      for (final c in g['coordinates'] as List)
        LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble()),
    ];
  }
  final s = g as String;
  final out = <LatLng>[];
  var i = 0, lat = 0, lon = 0;
  int next() {
    var shift = 0, r = 0, b = 0;
    do {
      b = s.codeUnitAt(i++) - 63;
      r |= (b & 31) << shift;
      shift += 5;
    } while (b >= 32);
    return (r & 1) == 1 ? ~(r >> 1) : r >> 1;
  }

  while (i < s.length) {
    lat += next();
    lon += next();
    out.add(LatLng(lat / 1e6, lon / 1e6));
  }
  return out;
}

Future<RouteResult> _fetchOnce(List<LatLng> waypoints) async {
  final coords = waypoints
      .map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}')
      .join(';');
  final params = <String, String>{
    'overview': 'full',
    'geometries': 'geojson',
    'steps': 'true',
    'alternatives': 'false',
  };
  final uri = Uri.https('router.project-osrm.org', '/route/v1/driving/$coords', params);
  final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
  final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (res.statusCode != 200 || j['code'] != 'Ok') {
    throw Exception(j['message']?.toString() ?? 'Rota bulunamadı');
  }
  return _parse(j, '');
}

RouteResult _parse(Map<String, dynamic> j, String exclude) {
  final route = (j['routes'] as List).first as Map<String, dynamic>;
  final pts = _geometry(route['geometry']);
  final cumulative = cumulativeDistances(pts);

  final steps = <RouteStep>[];
  double along = 0;
  for (final leg in (route['legs'] as List)) {
    for (final s in ((leg as Map)['steps'] as List)) {
      final step = s as Map<String, dynamic>;
      final man = step['maneuver'] as Map<String, dynamic>;
      final loc = man['location'] as List;
      steps.add(RouteStep(
        type: man['type']?.toString() ?? 'turn',
        modifier: man['modifier']?.toString() ?? '',
        road: _roadName(step),
        at: LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble()),
        along: along,
        exit: (man['exit'] as num?)?.toInt(),
      ));
      along += (step['distance'] as num?)?.toDouble() ?? 0;
    }
  }
  // OSRM'nin adım mesafeleri ile çizginin uzunluğu az farklı olabilir; ölçekle.
  final total = cumulative.isEmpty ? 0.0 : cumulative.last;
  final scale = along > 0 && total > 0 ? total / along : 1.0;
  final scaled = [
    for (final s in steps)
      RouteStep(
        type: s.type,
        modifier: s.modifier,
        road: s.road,
        at: s.at,
        along: s.along * scale,
        exit: s.exit,
      ),
  ];

  return RouteResult(
    excluded: exclude,
    points: pts,
    cumulative: cumulative,
    steps: scaled,
    distance: (route['distance'] as num).toDouble(),
    duration: (route['duration'] as num).toDouble(),
  );
}

String _roadName(Map<String, dynamic> step) {
  final ref = step['ref']?.toString() ?? '';
  final name = step['name']?.toString() ?? '';
  if (ref.isNotEmpty && name.isNotEmpty) return '$ref $name';
  return ref.isNotEmpty ? ref : name;
}

List<double> cumulativeDistances(List<LatLng> pts) {
  final out = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    out.add(out.last + _dist.as(LengthUnit.Meter, pts[i - 1], pts[i]));
  }
  return out;
}

/// Konumun rotaya göre durumu.
class RoutePos {
  RoutePos(this.along, this.offset, this.point);

  final double along; // rotanın başından metre
  final double offset; // rotadan sapma (metre)
  final LatLng point; // rotadaki en yakın nokta
}

/// Bir konumu rota çizgisine izdüşürür. [hintAlong] verilirse önce o civara bakar
/// (geri dönen yollarda yanlış parçaya atlamasın diye).
RoutePos project(RouteResult r, LatLng p, {double? hintAlong}) {
  final pts = r.points;
  if (pts.length < 2) return RoutePos(0, double.infinity, p);
  // Yerel düzlem: enlem/boylamı metreye çevir.
  final lat0 = p.latitude * math.pi / 180;
  final mx = 111320.0 * math.cos(lat0);
  const my = 110540.0;

  var best = RoutePos(0, double.infinity, pts.first);
  var bestScore = double.infinity;
  for (var i = 0; i < pts.length - 1; i++) {
    final a = pts[i], b = pts[i + 1];
    final ax = (a.longitude - p.longitude) * mx, ay = (a.latitude - p.latitude) * my;
    final bx = (b.longitude - p.longitude) * mx, by = (b.latitude - p.latitude) * my;
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    var t = len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2;
    t = t.clamp(0.0, 1.0);
    final px = ax + t * dx, py = ay + t * dy;
    final d = math.sqrt(px * px + py * py);
    final along = r.cumulative[i] + t * (r.cumulative[i + 1] - r.cumulative[i]);
    // İpucuna uzak parçalara küçük bir ceza: aynı yerden iki kez geçen rotalarda doğru parçayı seç.
    final penalty = hintAlong == null ? 0.0 : math.max(0.0, (hintAlong - along).abs() - 300) * 0.05;
    final score = d + penalty;
    if (score < bestScore) {
      bestScore = score;
      best = RoutePos(
        along,
        d,
        LatLng(a.latitude + t * (b.latitude - a.latitude),
            a.longitude + t * (b.longitude - a.longitude)),
      );
    }
  }
  return best;
}

String turkishInstruction(RouteStep s) {
  final road = s.road.isEmpty ? '' : ' · ${s.road}';
  String dir(String m) {
    switch (m) {
      case 'left':
        return 'Sola dön';
      case 'right':
        return 'Sağa dön';
      case 'slight left':
        return 'Hafif sola';
      case 'slight right':
        return 'Hafif sağa';
      case 'sharp left':
        return 'Keskin sola dön';
      case 'sharp right':
        return 'Keskin sağa dön';
      case 'uturn':
        return 'U dönüşü yap';
      default:
        return 'Düz devam et';
    }
  }

  switch (s.type) {
    case 'depart':
      return 'Yola çık$road';
    case 'arrive':
      return 'Varış noktası';
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
      return s.exit != null ? 'Dönelden ${s.exit}. çıkış$road' : 'Dönele gir$road';
    case 'exit roundabout':
    case 'exit rotary':
      return 'Dönelden çık$road';
    case 'merge':
      return 'Yola katıl$road';
    case 'on ramp':
      return 'Bağlantı yoluna gir$road';
    case 'off ramp':
      return 'Yoldan çık$road';
    case 'fork':
      return '${s.modifier.contains('left') ? 'Çatalda sola' : 'Çatalda sağa'}$road';
    case 'end of road':
      return '${s.modifier.contains('left') ? 'Yolun sonunda sola' : 'Yolun sonunda sağa'}$road';
    case 'continue':
    case 'new name':
      return s.modifier.contains('left') || s.modifier.contains('right')
          ? '${dir(s.modifier)}$road'
          : 'Düz devam et$road';
    default:
      return '${dir(s.modifier)}$road';
  }
}

/// Sesli tarif için: "300 metre sonra sağa dön".
String spokenInstruction(RouteStep s, double meters) {
  final when = meters < 40 ? 'Şimdi' : '${roundDistance(meters)} sonra';
  final what = turkishInstruction(s).split(' · ').first.toLowerCase();
  return '$when $what';
}

/// 1234 → "1,2 kilometre", 340 → "350 metre"
String roundDistance(double m) {
  if (m >= 1000) {
    final km = (m / 100).round() / 10;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} kilometre';
  }
  final r = m < 100 ? (m / 10).round() * 10 : (m / 50).round() * 50;
  return '$r metre';
}

/// Ekranda kısa: "350 m", "1,2 km"
String shortDistance(double m) {
  if (m >= 1000) {
    final km = m / 1000;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} km';
  }
  final r = m < 100 ? (m / 10).round() * 10 : (m / 50).round() * 50;
  return '$r m';
}
