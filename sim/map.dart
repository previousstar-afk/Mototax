// Harita ekranlarını gerçek karolarla çizip resmini kaydeder.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:latlong2/latlong.dart';
import 'package:motocall/core/convoy.dart';
import 'package:motocall/core/profile.dart';
import 'package:motocall/core/routing.dart';
import 'package:motocall/screens/navigation_screen.dart';
import 'package:motocall/screens/route_plan_screen.dart';
import 'package:motocall/theme.dart';
import 'package:motocall/widgets/convoy_map.dart';

final _keys = [GlobalKey(), GlobalKey()];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Profile.load();
  await Profile.save(name: 'Ahmet', phone: '');
  final stops = [
    Place(name: 'Konak Meydanı', detail: 'Konak, İzmir', point: const LatLng(38.4189, 27.1287)),
    Place(name: 'Bornova', detail: 'Bornova, İzmir', point: const LatLng(38.4622, 27.2176)),
  ];
  final r = await fetchRoute([for (final s in stops) s.point]);
  final c = Convoy.i;
  final me = Profile.me.id;
  c
    ..code = '482913'
    ..name = 'Ege Turu'
    ..leaderId = me
    ..connection = 'bağlı'
    ..stops = stops
    ..route = r
    ..routeVersion = 1
    ..myPos = r.points[r.points.length ~/ 3]
    ..myHeading = 60;
  c.members[me] = Member(me, 'Ahmet', '')..pos = c.myPos;
  c.members['f'] = Member('f', 'Filiz', '')..pos = r.points[r.points.length ~/ 3 - 6];
  Widget phone(GlobalKey k, Widget w) => RepaintBoundary(
        key: k,
        child: SizedBox(width: 390, height: 844,
            child: MaterialApp(debugShowCheckedModeBanner: false, theme: MC.theme(), home: w)),
      );
  runApp(Directionality(
    textDirection: TextDirection.ltr,
    child: FittedBox(
      child: Row(children: [
        phone(_keys[0], const RoutePlanScreen()),
        phone(_keys[1], const NavigationScreen()),
      ]),
    ),
  ));
  Future<void> shot(GlobalKey k, String n) async {
    final b = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final im = await b.toImage(pixelRatio: 2);
    final d = await im.toByteData(format: ui.ImageByteFormat.png);
    File('/tmp/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
  }

  await Future.delayed(const Duration(seconds: 15));
  await shot(_keys[0], 'harita_rota');
  await shot(_keys[1], 'harita_gunduz');
  mapNight.value = true;
  await Future.delayed(const Duration(seconds: 6));
  await shot(_keys[1], 'harita_gece');
  exit(0);
}
