import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/convoy.dart';
import 'core/profile.dart';
import 'screens/alerts.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'theme.dart';

final navKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
    systemNavigationBarColor: MC.night,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  await Profile.load();
  runApp(const MotoCallApp());
}

class MotoCallApp extends StatelessWidget {
  const MotoCallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MotoCall',
      debugShowCheckedModeBanner: false,
      theme: MC.theme(),
      navigatorKey: navKey,
      scaffoldMessengerKey: messengerKey,
      home: Profile.isSet ? const HomeScreen() : const ProfileScreen(first: true),
      builder: (context, child) => AlertHost(child: child ?? const SizedBox.shrink()),
    );
  }
}

/// Konvoydan gelen mola/acil uyarılarını hangi ekranda olunursa olsun açar.
class AlertHost extends StatefulWidget {
  const AlertHost({super.key, required this.child});

  final Widget child;

  @override
  State<AlertHost> createState() => _AlertHostState();
}

class _AlertHostState extends State<AlertHost> {
  StreamSubscription<ConvoyAlert>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = Convoy.i.alerts.listen(_onAlert);
  }

  void _onAlert(ConvoyAlert a) {
    if (a.fromMe) {
      final text = a.kind == 'acil'
          ? 'Acil durum ekibe gönderildi.'
          : 'Mola isteğin ekibe gönderildi.';
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
      return;
    }
    final nav = navKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => a.kind == 'acil' ? EmergencyScreen(alert: a) : BreakAlertScreen(alert: a),
    ));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Her yerden kısa bilgi mesajı göstermek için.
void toast(String message) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
