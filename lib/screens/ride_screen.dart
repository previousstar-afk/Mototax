import 'package:flutter/material.dart';

import '../core/convoy.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/members.dart';
import '../widgets/ride_actions.dart';
import 'music_screen.dart';
import 'navigation_screen.dart';
import 'route_plan_screen.dart';

/// Yolda: konvoy sırası, kim konuşuyor, sustur / mola / acil.
class RideScreen extends StatefulWidget {
  const RideScreen({super.key});

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> {
  bool _left = false;

  @override
  void initState() {
    super.initState();
    Convoy.i.addListener(_watch);
  }

  @override
  void dispose() {
    Convoy.i.removeListener(_watch);
    super.dispose();
  }

  void _watch() {
    if (!mounted || _left || Convoy.i.active) return;
    _left = true;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _leave() async {
    final ok = await confirm(
      context,
      title: 'KONVOYDAN AYRIL?',
      message: 'Konuşma, müzik ve ortak rota bu telefonda kapanacak.',
      yes: 'AYRIL',
      no: 'KAL',
    );
    if (ok) await Convoy.i.leave();
  }

  void _openMap() {
    final c = Convoy.i;
    final page = c.stops.length >= 2 || !c.amLeader
        ? const NavigationScreen()
        : const RoutePlanScreen();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).popUntil((r) => r.isFirst);
      },
      child: Scaffold(
        backgroundColor: MC.night,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Convoy.i,
            builder: (context, _) {
              final c = Convoy.i;
              final members = c.ordered;
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EmergencyBanner(
                      onOpen: (a) => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => NavigationScreen(focus: a.pos, focusName: a.name))),
                    ),
                    Row(
                      children: [
                        RoundIcon(
                          icon: Icons.home_rounded,
                          label: 'Ana ekran',
                          onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(trUpper(c.name),
                                  style: MC.display(24), overflow: TextOverflow.ellipsis),
                              Text('${members.length} sürücü · ${c.connection}',
                                  style: MC.body(13, color: MC.grey)),
                            ],
                          ),
                        ),
                        StatusPill(
                          text: c.connection == 'bağlı' ? 'CANLI' : 'BAĞLANIYOR',
                          color: c.connection == 'bağlı' ? MC.green : MC.orange,
                          bg: c.connection == 'bağlı' ? MC.greenBg : const Color(0xFF2E2414),
                        ),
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
                    const SizedBox(height: 12),
                    if (c.voiceError != null) ...[
                      WarningBox(text: c.voiceError!),
                      const SizedBox(height: 8),
                    ],
                    if (c.locationError != null) ...[
                      WarningBox(text: c.locationError!, action: 'AÇ', onAction: c.fixLocation),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: _Chip(
                            icon: Icons.music_note_rounded,
                            text: c.musicOn ? (c.musicJoined ? 'Müzik açık' : 'Müzik var') : 'Müzik',
                            active: c.musicOn && c.musicJoined,
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const MusicScreen())),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _Chip(
                            icon: Icons.map_rounded,
                            text: c.stops.length >= 2 ? 'Navigasyon' : 'Harita',
                            active: c.stops.length >= 2,
                            onTap: _openMap,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          icon: c.speaker ? Icons.volume_up_rounded : Icons.headphones_rounded,
                          text: c.speaker ? 'Hoparlör' : 'Kask',
                          active: false,
                          onTap: c.toggleSpeaker,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Stack(
                          children: [
                            const Positioned.fill(child: ColoredBox(color: MC.road)),
                            const Positioned(
                              top: 0,
                              bottom: 0,
                              left: 14,
                              width: 4,
                              child: ColoredBox(color: Color(0x80F2F0EA)),
                            ),
                            const Positioned(
                              top: 0,
                              bottom: 0,
                              right: 14,
                              width: 4,
                              child: ColoredBox(color: Color(0x80F2F0EA)),
                            ),
                            const Positioned.fill(
                              child: Center(child: DashedLane(dash: 40, gap: 32)),
                            ),
                            ListView.separated(
                              padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
                              itemCount: members.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 14),
                              itemBuilder: (_, i) => MemberRow(member: members[i], compact: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const RideActions(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.onTap, this.active = false});

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? MC.yellow : MC.card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: active ? MC.asphalt : MC.yellow, size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: MC.body(14,
                        weight: FontWeight.w600, color: active ? MC.asphalt : MC.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
