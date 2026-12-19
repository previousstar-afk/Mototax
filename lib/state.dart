import 'package:flutter/foundation.dart';

/// Uygulamanın ortak durumu. 1. adımda her şey bu telefonda tutuluyor;
/// 2. adımda bu bilgiler sunucu üzerinden konvoydaki herkese gidecek.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState i = AppState._();

  bool muted = false;
  bool musicJoined = true;
  int musicVolume = 60; // 0-100, sadece bu telefondaki müzik sesi
  bool voiceFirst = true; // biri konuşunca müzik kendiliğinden kısılsın
  bool routeShared = false;
  String? emergencyFrom; // acil durum şeridi kimden geldiyse
  DateTime? rideStart;

  void toggleMute() {
    muted = !muted;
    notifyListeners();
  }

  void setMusicJoined(bool value) {
    musicJoined = value;
    notifyListeners();
  }

  void changeVolume(int delta) {
    musicVolume = (musicVolume + delta).clamp(0, 100).toInt();
    notifyListeners();
  }

  void toggleVoiceFirst() {
    voiceFirst = !voiceFirst;
    notifyListeners();
  }

  void shareRoute() {
    routeShared = true;
    notifyListeners();
  }

  void setEmergency(String? who) {
    emergencyFrom = who;
    notifyListeners();
  }

  /// Ekranlar açılırken çağrıldığı için dinleyicileri tetiklemiyor.
  void startRide() {
    rideStart ??= DateTime.now();
  }

  void endRide() {
    rideStart = null;
    muted = false;
    emergencyFrom = null;
    routeShared = false;
    musicJoined = true;
    notifyListeners();
  }
}
