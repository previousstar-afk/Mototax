import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:motocall/core/profile.dart';
import 'package:motocall/core/routing.dart';

RouteResult _line() {
  // Kuzeye 1 km, sonra doğuya 1 km giden basit rota.
  final pts = <LatLng>[
    const LatLng(38.0, 27.0),
    const LatLng(38.009, 27.0),
    const LatLng(38.009, 27.0114),
  ];
  final cum = cumulativeDistances(pts);
  return RouteResult(
    points: pts,
    cumulative: cum,
    steps: [
      RouteStep(type: 'depart', modifier: '', road: '', at: pts[0], along: 0),
      RouteStep(type: 'turn', modifier: 'right', road: 'D300', at: pts[1], along: cum[1]),
      RouteStep(type: 'arrive', modifier: '', road: '', at: pts[2], along: cum[2]),
    ],
    distance: cum.last,
    duration: cum.last / 15,
  );
}

void main() {
  test('kod sadeleştirme', () {
    expect(normalizeCode(' 482 913 '), '482913');
    for (var i = 0; i < 200; i++) {
      expect(newConvoyCode(), matches(RegExp(r'^[1-9]\d{5}$')));
    }
  });

  test('rota izdüşümü ve sapma', () {
    final r = _line();
    expect(r.cumulative.last, closeTo(2000, 60));
    final onRoute = project(r, const LatLng(38.0045, 27.0));
    expect(onRoute.offset, lessThan(5));
    expect(onRoute.along, closeTo(500, 20));
    final off = project(r, const LatLng(38.0045, 27.002));
    expect(off.offset, greaterThan(150));
  });

  test('Türkçe tarif', () {
    final r = _line();
    expect(r.steps[1].text, 'Sağa dön · D300');
    expect(spokenInstruction(r.steps[1], 300), '300 metre sonra sağa dön');
    expect(spokenInstruction(r.steps[1], 20), 'Şimdi sağa dön');
    expect(shortDistance(1234), '1,2 km');
    expect(shortDistance(343), '350 m');
  });
}
