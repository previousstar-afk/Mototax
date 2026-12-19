import 'package:flutter/material.dart';

import '../demo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ride_actions.dart';
import '../widgets/road_map.dart';
import 'music_screen.dart';

/// 6 · Ortak navigasyon — herkes aynı rotayı ve sıradaki dönüşü görür.
class NavigationScreen extends StatelessWidget {
  const NavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: const Color(0xFF1B1C1E),
      body: Stack(
        children: [
          // Harita ve bu telefonun konumu (ok)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = Size(box.maxWidth, box.maxHeight);
                final me = RoadMapPainter.toScreen(size, 170, 600);
                return Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: RoadMapPainter())),
                    Positioned(
                      left: me.dx - 18,
                      top: me.dy - 18,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: MC.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: MC.white.withValues(alpha: 0.2), spreadRadius: 6),
                          ],
                        ),
                        child: const Icon(Icons.navigation_rounded, color: MC.asphalt, size: 22),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Üstteki dönüş kartı, müzik kısayolu ve ekip şeridi
          SafeArea(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EmergencyBanner(),
                  const _TurnCard(),
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: const BoxDecoration(
                        color: MC.asphalt,
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
                      ),
                      child: Text.rich(
                        TextSpan(
                          style: MC.body(14),
                          children: const [
                            TextSpan(text: 'Sonra '),
                            TextSpan(
                              text: '2,1 km',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: ' düz devam'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _MapChip(
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const MusicScreen())),
                      ),
                      const SizedBox(width: 8),
                      RoundIcon(
                        icon: Icons.groups_rounded,
                        label: 'Ekip görünümüne dön',
                        bg: const Color(0xEB0F1011),
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _TeamRail(),
                ],
              ),
            ),
          ),

          // Alttaki varış bilgisi ve butonlar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + bottomInset),
              decoration: const BoxDecoration(
                color: MC.night,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('14:32', style: MC.display(36)),
                            Text('Varış · Çeşme Marina', style: MC.body(14, color: MC.grey)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('62 km', style: MC.display(22)),
                          Text('Mola: Urla, 9 km', style: MC.body(14, color: MC.grey)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const RideActions(height: 72),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnCard extends StatelessWidget {
  const _TurnCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(color: MC.yellow, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          const Icon(Icons.turn_right_rounded, color: MC.asphalt, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('300 m', style: MC.display(46, color: MC.asphalt, height: 0.95)),
                Text('Sağa dön · D300 Çeşme',
                    style: MC.body(16, color: MC.asphalt, weight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xEB0F1011),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(color: MC.yellow, shape: BoxShape.circle),
                child: const Icon(Icons.music_note_rounded, color: MC.asphalt, size: 18),
              ),
              const SizedBox(width: 8),
              Text('Ortak müzik', style: MC.body(14, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Haritanın solundaki ekip şeridi: kim nerede, kim konuşuyor.
class _TeamRail extends StatelessWidget {
  const _TeamRail();

  @override
  Widget build(BuildContext context) {
    Widget member(Rider r, String title, String? sub, {bool speaking = false}) {
      return Column(
        children: [
          Avatar(
            r.letter,
            size: 44,
            bg: speaking ? MC.asphalt : r.bg,
            fg: speaking ? MC.yellow : r.fg,
            ring: speaking ? MC.yellow : null,
            glow: speaking,
          ),
          const SizedBox(height: 4),
          Text(title,
              style: MC.body(12, color: speaking ? MC.yellow : MC.white, weight: FontWeight.w600)),
          if (sub != null) Text(sub, style: MC.body(11, color: MC.grey)),
        ],
      );
    }

    return Container(
      width: 84,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xEB0F1011),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Text('EKİP', style: MC.label(12, spacing: 2)),
          const SizedBox(height: 10),
          member(Demo.ahmet, 'Sen', 'lider'),
          const SizedBox(height: 12),
          member(Demo.filiz, 'Konuşuyor', '120 m geride', speaking: true),
          const SizedBox(height: 12),
          member(Demo.mert, Demo.mert.name, '340 m geride'),
        ],
      ),
    );
  }
}
