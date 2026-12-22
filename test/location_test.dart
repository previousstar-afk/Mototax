// Telefonun konumu kapalıyken konvoya girip sonradan açma durumu.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:motocall/core/convoy.dart';
import 'package:motocall/core/profile.dart';
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeGps extends GeolocatorPlatform with MockPlatformInterfaceMixin {
  bool on = false;
  LocationPermission perm = LocationPermission.whileInUse;
  StreamController<Position> stream = StreamController();

  @override
  Future<bool> isLocationServiceEnabled() async => on;
  @override
  Future<LocationPermission> checkPermission() async => perm;
  @override
  Future<LocationPermission> requestPermission() async => perm;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    stream = StreamController();
    return stream.stream; // duran telefon: akıştan hiç konum gelmez
  }

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async => Position(
        latitude: 40.09,
        longitude: 29.51,
        timestamp: DateTime.now(),
        accuracy: 5,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('konum sonradan açılınca uyarı kalkar ve konum gelir', () async {
    SharedPreferences.setMockInitialValues({'profile.id': 'a', 'profile.name': 'Sus'});
    await Profile.load();
    final gps = FakeGps();
    GeolocatorPlatform.instance = gps;
    final c = Convoy.i;
    await c.startLocationForTest();
    expect(c.locationError, contains('kapalı'));

    gps.on = true;
    await Future.delayed(const Duration(seconds: 4));
    expect(c.locationError, isNull);
    expect(c.myPos?.latitude, 40.09);

    gps.on = false;
    await Future.delayed(const Duration(seconds: 4));
    expect(c.locationError, contains('kapalı'));

    gps
      ..on = true
      ..perm = LocationPermission.denied;
    await Future.delayed(const Duration(seconds: 4));
    expect(c.locationError, contains('izni'));

    gps.perm = LocationPermission.whileInUse;
    await Future.delayed(const Duration(seconds: 4));
    expect(c.locationError, isNull);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
