import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../core/routing.dart';
import '../theme.dart';

/// Karanlık (asfalt renkli) OpenStreetMap haritası katmanı.
Widget darkTiles() => TileLayer(
      urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
      subdomains: const ['a', 'b', 'c', 'd'],
      userAgentPackageName: 'com.motocall.motocall',
      maxZoom: 19,
    );

/// Harita köşesindeki zorunlu kaynak yazısı.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      color: const Color(0x99000000),
      child: Text('© OpenStreetMap · © CARTO', style: MC.body(10, color: MC.grey)),
    );
  }
}

/// Rota çizgisi: geçilen kısım soluk, kalan kısım sarı.
List<Polyline> routeLines(RouteResult r, {double? doneAlong}) {
  if (doneAlong == null || doneAlong <= 0) {
    return [
      Polyline(
        points: r.points,
        strokeWidth: 7,
        color: MC.yellow,
        borderStrokeWidth: 2,
        borderColor: MC.asphalt,
      ),
    ];
  }
  final done = <LatLng>[];
  final rest = <LatLng>[];
  for (var i = 0; i < r.points.length; i++) {
    if (r.cumulative[i] <= doneAlong) {
      done.add(r.points[i]);
    } else {
      if (rest.isEmpty && done.isNotEmpty) rest.add(done.last);
      rest.add(r.points[i]);
    }
  }
  return [
    if (done.length > 1)
      Polyline(points: done, strokeWidth: 6, color: const Color(0xFF6B5A1E)),
    if (rest.length > 1)
      Polyline(
        points: rest,
        strokeWidth: 7,
        color: MC.yellow,
        borderStrokeWidth: 2,
        borderColor: MC.asphalt,
      ),
  ];
}

/// Durak işaretleri (1, 2, 3 ... son durak bayrak).
List<Marker> stopMarkers(List<Place> stops) {
  return [
    for (var i = 0; i < stops.length; i++)
      Marker(
        point: stops[i].point,
        width: 34,
        height: 34,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: i == stops.length - 1 ? MC.yellow : MC.asphalt,
            shape: BoxShape.circle,
            border: Border.all(color: i == stops.length - 1 ? MC.asphalt : MC.yellow, width: 3),
          ),
          child: i == stops.length - 1
              ? const Icon(Icons.flag_rounded, color: MC.asphalt, size: 18)
              : Text('${i + 1}', style: MC.display(15, color: MC.yellow, spacing: 0)),
        ),
      ),
  ];
}

/// Ekip üyelerinin canlı konumları (kendim hariç).
List<Marker> memberMarkers() {
  final c = Convoy.i;
  return [
    for (final m in c.members.values)
      if (m.id != Profile.me.id && m.pos != null)
        Marker(
          point: m.pos!,
          width: 46,
          height: 46,
          child: _MemberPin(member: m, speaking: c.isSpeaking(m.id), leader: m.id == c.leaderId),
        ),
  ];
}

class _MemberPin extends StatelessWidget {
  const _MemberPin({required this.member, required this.speaking, required this.leader});

  final Member member;
  final bool speaking;
  final bool leader;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: speaking ? MC.yellow : (leader ? MC.white : MC.line),
        shape: BoxShape.circle,
        border: Border.all(color: MC.asphalt, width: 3),
        boxShadow: speaking
            ? [BoxShadow(color: MC.yellow.withValues(alpha: 0.35), spreadRadius: 6)]
            : null,
      ),
      child: Text(
        member.letter,
        style: MC.display(18, color: speaking || leader ? MC.asphalt : MC.white, spacing: 0),
      ),
    );
  }
}

/// Benim konumum: yöne dönen ok.
Marker myMarker(LatLng p, double heading) => Marker(
      point: p,
      width: 44,
      height: 44,
      child: Container(
        decoration: BoxDecoration(
          color: MC.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: MC.white.withValues(alpha: 0.25), spreadRadius: 6)],
        ),
        child: Transform.rotate(
          angle: heading * 3.1415926535 / 180,
          child: const Icon(Icons.navigation_rounded, color: MC.asphalt, size: 26),
        ),
      ),
    );
