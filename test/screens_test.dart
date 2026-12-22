// Her ekranın gerçek verilerle görüntüsünü çeker (test/shots/*.png).
// GitHub'da `flutter test --update-goldens test/screens_test.dart` ile çalışır.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:motocall/core/convoy.dart';
import 'package:motocall/core/profile.dart';
import 'package:motocall/core/routing.dart';
import 'package:motocall/core/music.dart';
import 'package:motocall/screens/alerts.dart';
import 'package:motocall/screens/home_screen.dart';
import 'package:motocall/screens/invite_screen.dart';
import 'package:motocall/screens/lobby_screen.dart';
import 'package:motocall/screens/music_screen.dart';
import 'package:motocall/screens/navigation_screen.dart';
import 'package:motocall/screens/profile_screen.dart';
import 'package:motocall/screens/ride_screen.dart';
import 'package:motocall/screens/route_plan_screen.dart';
import 'package:motocall/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _key = GlobalKey();
RouteResult? _route;

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final file = File(f);
      if (!file.existsSync()) continue;
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }

  await family('Barlow', [
    'assets/fonts/Barlow-Regular.ttf',
    'assets/fonts/Barlow-Medium.ttf',
    'assets/fonts/Barlow-SemiBold.ttf',
  ]);
  await family('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-SemiBold.ttf',
    'assets/fonts/BarlowCondensed-ExtraBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await family('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

Future<void> _shot(WidgetTester t, Widget screen, String name, {int waitMs = 0}) async {
  t.view.physicalSize = const Size(1170, 2532);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(theme: MC.theme(), debugShowCheckedModeBanner: false, home: screen),
  ));
  await t.pump(const Duration(milliseconds: 400));
  if (waitMs > 0) {
    await t.runAsync(() => Future.delayed(Duration(milliseconds: waitMs)));
    await t.pump(const Duration(milliseconds: 400));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await t.pump(const Duration(milliseconds: 400));
  }
  await expectLater(find.byKey(_key), matchesGoldenFile('shots/$name.png'));
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 40));
}

void _setupConvoy({bool started = true}) {
  final c = Convoy.i;
  c.code = '482913';
  c.name = 'Ege Turu';
  c.leaderId = Profile.me.id;
  c.started = started;
  c.joined = true;
  c.connection = 'bağlı';
  c.members
    ..clear()
    ..[Profile.me.id] = (Member(Profile.me.id, 'Ahmet', '05001112233')
      ..pos = const LatLng(38.3905, 27.0450))
    ..['filiz'] = (Member('filiz', 'Filiz', '05004445566')
      ..pos = const LatLng(38.3820, 27.0080))
    ..['mert'] = Member('mert', 'Mert', '');
  c.myPos = const LatLng(38.3905, 27.0450);
  c.myHeading = 250;
  c.stops = [
    Place(name: 'Konumum', detail: 'Çıkış noktası', point: const LatLng(38.4370, 27.1430)),
    Place(name: 'Urla İskele', detail: 'Urla, İzmir', point: const LatLng(38.3240, 26.7660)),
    Place(name: 'Çeşme Marina', detail: 'Çeşme, İzmir', point: const LatLng(38.3240, 26.3030)),
  ];
  c.route = _route;
  c.routeVersion = 1;
  final r = _route;
  if (r != null && r.points.length > 200) {
    // Konumları gerçek rotanın üzerine koy: ben önde, Filiz ve Mert arkada.
    c.myPos = r.points[160];
    c.members[Profile.me.id]!.pos = r.points[160];
    c.members['filiz']!.pos = r.points[120];
    c.members['mert']!.pos = r.points[60];
  }
  c.station = Station(name: 'Power POP', url: 'https://example.com/x', tags: 'pop, hits');
  c.musicOn = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Test ortamında telefon eklentileri yok; yerlerine boş cevap verilir.
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => Directory.systemTemp.path);
    m.setMockMethodCallHandler(
        const MethodChannel('com.ryanheise.just_audio.methods'), (_) async => <String, dynamic>{});
    HttpOverrides.global = null; // gerçek internet (harita, rota, radyo)
    SharedPreferences.setMockInitialValues({
      'profile.id': 'ahmet1',
      'profile.name': 'Ahmet',
      'profile.phone': '05001112233',
    });
    await Profile.load();
    await _loadFonts();
    try {
      _route = await fetchRoute(const [
        LatLng(38.4370, 27.1430),
        LatLng(38.3240, 26.7660),
        LatLng(38.3240, 26.3030),
      ]);
    } catch (e) {
      // ignore: avoid_print
      print('rota alınamadı: $e');
    }
  });

  testWidgets('01 profil', (t) async {
    await _shot(t, const ProfileScreen(first: true), '01_profil');
  });

  testWidgets('02 ana ekran', (t) async {
    await _shot(t, const HomeScreen(), '02_ana');
  });

  testWidgets('03 lobi', (t) async {
    _setupConvoy(started: false);
    await _shot(t, const LobbyScreen(), '03_lobi');
  });

  testWidgets('04 davet', (t) async {
    _setupConvoy(started: false);
    Convoy.i.leaderId = 'filiz';
    Convoy.i.joined = false;
    await _shot(t, const InviteScreen(), '04_davet');
  });

  testWidgets('05 yolda', (t) async {
    _setupConvoy();
    await _shot(t, const RideScreen(), '05_yolda');
  });

  testWidgets('06 rota', (t) async {
    _setupConvoy();
    await _shot(t, const RoutePlanScreen(), '06_rota', waitMs: 5000);
  });

  testWidgets('07 navigasyon', (t) async {
    _setupConvoy();
    await _shot(t, const NavigationScreen(), '07_navigasyon', waitMs: 5000);
  });

  testWidgets('08 muzik', (t) async {
    _setupConvoy();
    await _shot(t, const MusicScreen(), '08_muzik', waitMs: 4000);
  });

  testWidgets('09 mola', (t) async {
    _setupConvoy();
    final a = ConvoyAlert(
        kind: 'mola', fromId: 'filiz', name: 'Filiz', phone: '05004445566', at: DateTime.now());
    await _shot(t, BreakAlertScreen(alert: a), '09_mola');
  });

  testWidgets('10 acil', (t) async {
    _setupConvoy();
    final a = ConvoyAlert(
      kind: 'acil',
      fromId: 'filiz',
      name: 'Filiz',
      phone: '05004445566',
      at: DateTime.now(),
      pos: const LatLng(38.3820, 27.0080),
    );
    await _shot(t, EmergencyScreen(alert: a), '10_acil');
  });
}
