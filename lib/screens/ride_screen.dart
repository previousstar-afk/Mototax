import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../demo.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ride_actions.dart';
import 'music_screen.dart';
import 'navigation_screen.dart';
import 'route_plan_screen.dart';

/// 4 · Yolda — konvoy sırası ve kimin konuştuğu.
class RideScreen extends StatefulWidget {
  const RideScreen({super.key});

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    AppState.i.startRide();
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String _elapsed() {
    final start = AppState.i.rideStart ?? DateTime.now();
    final d = DateTime.now().difference(start);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? '$h sa $m dk' : '$m dk';
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: MC.card,
        title: Text('KONVOYDAN AYRIL?', style: MC.display(24)),
        content: Text('Konuşma ve ortak rota bu telefonda kapanacak.', style: MC.body(15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('KAL', style: MC.display(18, color: MC.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('AYRIL', style: MC.display(18, color: MC.red)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    AppState.i.endRide();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _openMap() {
    final page = AppState.i.routeShared ? const NavigationScreen() : const RoutePlanScreen();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MC.night,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EmergencyBanner(),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Demo.convoyName, style: MC.display(26)),
                        Text('3 sürücü · ${_elapsed()}', style: MC.body(13, color: MC.grey)),
                      ],
                    ),
                  ),
                  const StatusPill(text: 'CANLI', color: MC.green, bg: MC.greenBg),
                  const SizedBox(width: 8),
                  RoundIcon(
                    icon: Icons.logout_rounded,
                    label: 'Konvoydan ayrıl',
                    bg: Colors.transparent,
                    fg: const Color(0xFFFF8A80),
                    radius: 14,
                    borderColor: MC.red,
                    onTap: _leave,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _Chip(
                      icon: Icons.music_note_rounded,
                      text: 'Ortak müzik',
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const MusicScreen())),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Chip(icon: Icons.map_rounded, text: 'Harita', onTap: _openMap),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Expanded(child: _RoadPanel()),
              const SizedBox(height: 20),
              const RideActions(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MC.card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: MC.yellow, size: 20),
              const SizedBox(width: 8),
              Text(text, style: MC.body(15, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yolun üstünde konvoy sırası.
class _RoadPanel extends StatelessWidget {
  const _RoadPanel();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: const [
          Positioned.fill(child: ColoredBox(color: MC.road)),
          Positioned(top: 0, bottom: 0, left: 18, width: 4, child: ColoredBox(color: Color(0x80F2F0EA))),
          Positioned(top: 0, bottom: 0, right: 18, width: 4, child: ColoredBox(color: Color(0x80F2F0EA))),
          Positioned.fill(child: Center(child: DashedLane(dash: 40, gap: 32))),
          Align(
            alignment: Alignment(0, -0.82),
            child: _RiderTag(rider: Demo.ahmet, note: 'lider · sen'),
          ),
          Align(
            alignment: Alignment(0, -0.05),
            child: _SpeakingTag(rider: Demo.filiz),
          ),
          Align(
            alignment: Alignment(0, 0.82),
            child: _RiderTag(rider: Demo.mert, note: '340 m geride'),
          ),
        ],
      ),
    );
  }
}

class _RiderTag extends StatelessWidget {
  const _RiderTag({required this.rider, required this.note});

  final Rider rider;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      decoration: BoxDecoration(color: MC.night, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(rider.letter, size: 44, bg: rider.bg, fg: rider.fg),
          const SizedBox(width: 10),
          Text(rider.name, style: MC.body(16, weight: FontWeight.w600)),
          Text(' · $note', style: MC.body(13, color: MC.grey)),
        ],
      ),
    );
  }
}

/// Konuşan kişi: sarı etiket ve oynayan ses dalgası.
class _SpeakingTag extends StatefulWidget {
  const _SpeakingTag({required this.rider});

  final Rider rider;

  @override
  State<_SpeakingTag> createState() => _SpeakingTagState();
}

class _SpeakingTagState extends State<_SpeakingTag> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
      decoration: BoxDecoration(
        color: MC.yellow,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [BoxShadow(color: MC.yellow.withValues(alpha: 0.22), spreadRadius: 8)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(widget.rider.letter, size: 52, bg: MC.asphalt, fg: MC.yellow),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.rider.name,
                  style: MC.body(18, color: MC.asphalt, weight: FontWeight.w600)),
              Text('konuşuyor', style: MC.body(13, color: MC.asphalt, weight: FontWeight.w500)),
            ],
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 28,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(5, (i) {
                  final base = [10.0, 22.0, 14.0, 26.0, 12.0][i];
                  final wave = reduceMotion
                      ? 1.0
                      : 0.55 + 0.45 * math.sin((_c.value * 2 * math.pi) + i * 1.3).abs();
                  return Container(
                    width: 4,
                    height: base * wave,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: MC.asphalt,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
