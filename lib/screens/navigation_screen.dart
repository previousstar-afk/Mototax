import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:latlong2/latlong.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../core/routing.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/convoy_map.dart';
import '../widgets/members.dart';
import '../widgets/ride_actions.dart';
import 'music_screen.dart';
import 'route_plan_screen.dart';

/// Ortak navigasyon: herkes aynı rotayı ve birbirini canlı görür.
/// Sıradaki dönüş sesli söylenir, rotadan çıkılırsa yeni rota hesaplanır.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, this.focus, this.focusName});

  /// Acil durumda gidilecek nokta (varsa haritada kırmızı gösterilir).
  final LatLng? focus;
  final String? focusName;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _map = MapController();
  final _tts = FlutterTts();
  bool _ready = false;
  bool _follow = true;
  bool _voiceGuide = true;

  RouteResult? _personal; // rotadan çıkınca bana özel yeni rota
  int _sharedVersion = 0;
  int _offCount = 0;
  bool _rerouting = false;
  DateTime _lastReroute = DateTime.fromMillisecondsSinceEpoch(0);
  final Set<String> _spoken = {};
  Map<int, double> _stopAlong = {};
  RouteResult? _stopAlongFor;
  bool _arrivedSaid = false;

  @override
  void initState() {
    super.initState();
    _follow = widget.focus == null;
    _sharedVersion = Convoy.i.routeVersion;
    Convoy.i.addListener(_onConvoy);
    _setupTts();
  }

  Future<void> _setupTts() async {
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  @override
  void dispose() {
    Convoy.i.removeListener(_onConvoy);
    _tts.stop();
    super.dispose();
  }

  RouteResult? get _route => _personal ?? Convoy.i.route;

  void _onConvoy() {
    final c = Convoy.i;
    if (!mounted) return;
    if (!c.active) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (c.routeVersion != _sharedVersion) {
      _sharedVersion = c.routeVersion;
      _personal = null;
      _spoken.clear();
      _arrivedSaid = false;
    }
    final me = c.myPos;
    if (me != null && _follow && _ready) {
      _map.move(me, _map.camera.zoom < 13 ? 16 : _map.camera.zoom);
    }
    final r = _route;
    // Rota takibi sadece yeni bir GPS konumu geldiğinde (ekran yenilemelerinde değil).
    if (me != null && r != null && (me != _lastTracked || r != _lastRoute)) {
      _lastTracked = me;
      _lastRoute = r;
      _track(r, me);
    }
  }

  LatLng? _lastTracked;
  RouteResult? _lastRoute;

  void _track(RouteResult r, LatLng me) {
    final proj = project(r, me);
    // Rotadan çıktı mı? (GPS sapmalarına takılmasın diye üst üste birkaç ölçüm)
    if (proj.offset > 60) {
      _offCount++;
    } else {
      _offCount = 0;
    }
    if (_offCount >= 3 &&
        !_rerouting &&
        DateTime.now().difference(_lastReroute).inSeconds > 20) {
      _reroute(r, me, proj.along);
    }
    if (!_voiceGuide || proj.offset > 60) return;
    final idx = _nextStepIndex(r, proj.along);
    if (idx == null) return;
    final step = r.steps[idx];
    final dist = step.along - proj.along;
    if (step.type == 'arrive') {
      if (dist < 40 && !_arrivedSaid) {
        _arrivedSaid = true;
        _say('Varış noktasına ulaştın');
      }
      return;
    }
    String? key;
    if (dist <= 60) {
      key = 'now';
    } else if (dist <= 300 && dist > 120) {
      key = 'mid';
    } else if (dist <= 900 && dist > 500) {
      key = 'far';
    }
    if (key == null) return;
    final id = '${identityHashCode(r)}-$idx-$key';
    if (_spoken.add(id)) _say(spokenInstruction(step, dist));
  }

  int? _nextStepIndex(RouteResult r, double along) {
    for (var i = 0; i < r.steps.length; i++) {
      if (r.steps[i].type == 'depart') continue;
      if (r.steps[i].along > along + 5) return i;
    }
    return null;
  }

  Future<void> _say(String text) async {
    try {
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> _reroute(RouteResult r, LatLng me, double myAlong) async {
    final c = Convoy.i;
    if (c.stops.length < 2) return;
    _rerouting = true;
    _lastReroute = DateTime.now();
    setState(() {});
    try {
      final shared = c.route ?? r;
      final remaining = <LatLng>[];
      for (var i = 1; i < c.stops.length; i++) {
        final a = project(shared, c.stops[i].point).along;
        final mine = project(shared, me).along;
        if (a > mine - 30 || i == c.stops.length - 1) remaining.add(c.stops[i].point);
      }
      final nr = await fetchRoute([me, ...remaining], options: c.options);
      if (!mounted) return;
      _personal = nr;
      _offCount = 0;
      _spoken.clear();
      _say('Yeni rota hesaplandı');
    } catch (_) {
      // İnternet yoksa eski rota kalır; birazdan yeniden denenir.
    } finally {
      _rerouting = false;
      if (mounted) setState(() {});
    }
  }

  /// Durakların rota üzerindeki yeri (sıradaki durağı bulmak için).
  Map<int, double> _stopsAlong(RouteResult r) {
    if (_stopAlongFor == r) return _stopAlong;
    final stops = Convoy.i.stops;
    _stopAlong = {for (var i = 1; i < stops.length; i++) i: project(r, stops[i].point).along};
    _stopAlongFor = r;
    return _stopAlong;
  }

  void _recenter() {
    setState(() => _follow = true);
    final me = Convoy.i.myPos;
    if (me != null && _ready) _map.move(me, 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MC.night,
      body: ListenableBuilder(
        listenable: Convoy.i,
        builder: (context, _) {
          final c = Convoy.i;
          final me = c.myPos;
          final r = _route;
          final proj = (r != null && me != null) ? project(r, me) : null;
          final onRoute = proj != null && proj.offset <= 60;
          final nextIdx = (r != null && proj != null && onRoute) ? _nextStepIndex(r, proj.along) : null;
          final next = nextIdx != null ? r!.steps[nextIdx] : null;
          final after = (nextIdx != null && nextIdx + 1 < r!.steps.length) ? r.steps[nextIdx + 1] : null;
          final distToNext = next != null ? next.along - proj!.along : null;

          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: widget.focus ??
                        me ??
                        (c.stops.isNotEmpty ? c.stops.first.point : const LatLng(39.0, 35.0)),
                    initialZoom: widget.focus != null || me != null ? 16 : 6,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onMapReady: () => _ready = true,
                    onPositionChanged: (camera, hasGesture) {
                      if (hasGesture && _follow) setState(() => _follow = false);
                    },
                  ),
                  children: [
                    mapTiles(),
                    if (r != null)
                      PolylineLayer(polylines: routeLines(r, doneAlong: onRoute ? proj!.along : null)),
                    MarkerLayer(markers: [
                      ...stopMarkers(c.stops),
                      ...memberMarkers(),
                      if (widget.focus != null)
                        Marker(
                          point: widget.focus!,
                          width: 48,
                          height: 48,
                          child: const Icon(Icons.warning_rounded, color: MC.red, size: 44),
                        ),
                      if (me != null) myMarker(me, c.myHeading),
                    ]),
                  ],
                ),
              ),

              // Üst kısım
              SafeArea(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EmergencyBanner(),
                      _topCard(c, r, next, distToNext, onRoute),
                      if (after != null && onRoute && c.locationError == null)
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: const BoxDecoration(
                              color: MC.asphalt,
                              borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
                            ),
                            child: Text('Sonra: ${after.text}',
                                style: MC.body(14), overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          RoundIcon(
                            icon: Icons.arrow_back_rounded,
                            label: 'Geri',
                            bg: const Color(0xEB0F1011),
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(width: 8),
                          RoundIcon(
                            icon: Icons.music_note_rounded,
                            label: 'Ortak müzik',
                            bg: c.musicOn && c.musicJoined ? MC.yellow : const Color(0xEB0F1011),
                            fg: c.musicOn && c.musicJoined ? MC.asphalt : MC.white,
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const MusicScreen())),
                          ),
                          const SizedBox(width: 8),
                          RoundIcon(
                            icon: _voiceGuide ? Icons.record_voice_over_rounded : Icons.voice_over_off_rounded,
                            label: _voiceGuide ? 'Sesli tarifi kapat' : 'Sesli tarifi aç',
                            bg: const Color(0xEB0F1011),
                            onTap: () => setState(() => _voiceGuide = !_voiceGuide),
                          ),
                          const SizedBox(width: 8),
                          ValueListenableBuilder<bool>(
                            valueListenable: mapNight,
                            builder: (_, night, __) => RoundIcon(
                              icon: night ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                              label: night ? 'Gündüz haritası' : 'Gece haritası',
                              bg: const Color(0xEB0F1011),
                              onTap: () => mapNight.value = !night,
                            ),
                          ),
                          const SizedBox(width: 8),
                          RoundIcon(
                            icon: Icons.alt_route_rounded,
                            label: c.amLeader ? 'Rotayı düzenle' : 'Durakları gör',
                            bg: const Color(0xEB0F1011),
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const RoutePlanScreen())),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _TeamRail(),
                    ],
                  ),
                ),
              ),

              // Alt kısım
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 16, bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!_follow)
                            RoundIcon(
                              icon: Icons.my_location_rounded,
                              label: 'Konumuma dön',
                              size: 52,
                              radius: 26,
                              bg: MC.yellow,
                              fg: MC.asphalt,
                              onTap: _recenter,
                            ),
                        ],
                      ),
                    ),
                    const Align(alignment: Alignment.centerLeft, child: MapCredit()),
                    Container(
                      padding: EdgeInsets.fromLTRB(
                          20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
                      decoration: const BoxDecoration(
                        color: MC.night,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _bottomInfo(c, r, proj, onRoute),
                          const SizedBox(height: 14),
                          const RideActions(height: 72),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topCard(Convoy c, RouteResult? r, RouteStep? next, double? dist, bool onRoute) {
    String big;
    String small;
    IconData icon;
    if (c.locationError != null) {
      big = 'KONUM YOK';
      small = c.locationError!;
      icon = Icons.location_disabled_rounded;
    } else if (c.stops.length < 2) {
      big = 'ROTA YOK';
      small = c.amLeader
          ? 'Rota belirlemek için sağdaki rota düğmesine bas.'
          : 'Lider rota belirleyince burada görünecek.';
      icon = Icons.alt_route_rounded;
    } else if (r == null) {
      big = c.routing ? 'HESAPLANIYOR' : 'ROTA HAZIR DEĞİL';
      small = c.routeError ?? 'Rota hesaplanıyor…';
      icon = Icons.hourglass_top_rounded;
    } else if (c.myPos == null) {
      big = 'KONUM BEKLENİYOR';
      small = 'GPS sinyali bekleniyor…';
      icon = Icons.gps_not_fixed_rounded;
    } else if (!onRoute) {
      big = _rerouting ? 'YENİ ROTA' : 'ROTA DIŞINDASIN';
      small = _rerouting ? 'Bulunduğun yerden yeni rota hesaplanıyor…' : 'Rotaya dön ya da yeni rota bekle.';
      icon = Icons.wrong_location_rounded;
    } else if (next == null) {
      big = 'VARDIN';
      small = 'Varış noktasına ulaştın.';
      icon = Icons.flag_rounded;
    } else {
      big = shortDistance(dist ?? 0);
      small = next.text;
      icon = maneuverIcon(next);
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(color: MC.yellow, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          Icon(icon, color: MC.asphalt, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(big, style: MC.display(40, color: MC.asphalt, height: 0.95)),
                Text(small,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MC.body(15, color: MC.asphalt, weight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomInfo(Convoy c, RouteResult? r, RoutePos? proj, bool onRoute) {
    if (r == null || proj == null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              c.stops.length >= 2 ? (c.stops.last.name) : trUpper(c.name),
              style: MC.display(24),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text('${c.members.length} sürücü', style: MC.body(14, color: MC.grey)),
        ],
      );
    }
    final remaining = (r.cumulative.last - proj.along).clamp(0, double.infinity).toDouble();
    final secs = remaining / r.speed;
    final eta = DateTime.now().add(Duration(seconds: secs.round()));
    String two(int v) => v.toString().padLeft(2, '0');

    String nextStop = c.stops.isNotEmpty ? c.stops.last.name : '';
    final along = _stopsAlong(r);
    for (var i = 1; i < c.stops.length; i++) {
      final a = along[i];
      if (a != null && a > proj.along + 30) {
        nextStop = '${i == c.stops.length - 1 ? 'Varış' : 'Durak'}: ${c.stops[i].name}';
        break;
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${two(eta.hour)}:${two(eta.minute)}', style: MC.display(36)),
              Text(nextStop,
                  style: MC.body(14, color: MC.grey), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(shortDistance(remaining), style: MC.display(24)),
            Text(_mins(secs), style: MC.body(14, color: MC.grey)),
          ],
        ),
      ],
    );
  }

  static String _mins(double s) {
    final m = (s / 60).round();
    return m < 60 ? '$m dk' : '${m ~/ 60} sa ${m % 60} dk';
  }
}

IconData maneuverIcon(RouteStep s) {
  final m = s.modifier;
  switch (s.type) {
    case 'arrive':
      return Icons.flag_rounded;
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
    case 'exit roundabout':
    case 'exit rotary':
      return m.contains('left') ? Icons.roundabout_left_rounded : Icons.roundabout_right_rounded;
    case 'fork':
      return m.contains('left') ? Icons.fork_left_rounded : Icons.fork_right_rounded;
    case 'merge':
      return Icons.merge_rounded;
  }
  switch (m) {
    case 'left':
      return Icons.turn_left_rounded;
    case 'right':
      return Icons.turn_right_rounded;
    case 'slight left':
      return Icons.turn_slight_left_rounded;
    case 'slight right':
      return Icons.turn_slight_right_rounded;
    case 'sharp left':
      return Icons.turn_sharp_left_rounded;
    case 'sharp right':
      return Icons.turn_sharp_right_rounded;
    case 'uturn':
      return Icons.u_turn_left_rounded;
    default:
      return Icons.straight_rounded;
  }
}

/// Haritanın solunda ekip: kim nerede, kim konuşuyor.
class _TeamRail extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Convoy.i;
    final list = c.ordered.where((m) => m.id != Profile.me.id).take(5).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xEB0F1011),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Text('EKİP', style: MC.label(12, spacing: 2)),
          for (final m in list) ...[
            const SizedBox(height: 10),
            Avatar(
              m.letter,
              size: 42,
              bg: c.isSpeaking(m.id) ? MC.asphalt : (m.id == c.leaderId ? MC.white : MC.line),
              fg: c.isSpeaking(m.id) ? MC.yellow : (m.id == c.leaderId ? MC.asphalt : MC.white),
              ring: c.isSpeaking(m.id) ? MC.yellow : null,
              glow: c.isSpeaking(m.id),
            ),
            const SizedBox(height: 3),
            Text(m.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MC.body(12,
                    weight: FontWeight.w600, color: c.isSpeaking(m.id) ? MC.yellow : MC.white)),
            Text(relativeText(m),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: MC.body(11, color: MC.grey, height: 1.2)),
          ],
        ],
      ),
    );
  }
}
