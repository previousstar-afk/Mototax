import 'package:flutter/material.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'lobby_screen.dart';
import 'ride_screen.dart';

/// Kodla bulunan konvoy: katılmadan önce kim, kaç kişi olduğu görülür.
class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  bool _accepted = false;

  Future<void> _accept() async {
    _accepted = true;
    await Convoy.i.join();
    if (!mounted) return;
    final page = Convoy.i.started ? const RideScreen() : const LobbyScreen();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _decline() async {
    await Convoy.i.leave();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    if (!_accepted && Convoy.i.active && !Convoy.i.joined) {
      // Ekran kapanırken dinleyicileri tetiklememek için bir sonraki adımda.
      Future.microtask(Convoy.i.leave);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MC.yellow,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Convoy.i,
          builder: (context, _) {
            final c = Convoy.i;
            final leaderName = c.leader?.name ?? 'Lider';
            return FillScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('KONVOY DAVETİ', style: MC.label(15, color: MC.asphalt)),
                  const SizedBox(height: 36),
                  Row(
                    children: [
                      Avatar(
                        leaderName.isEmpty ? '?' : leaderName.substring(0, 1).toUpperCase(),
                        size: 64,
                        bg: MC.asphalt,
                        fg: MC.yellow,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: MC.body(18, color: MC.asphalt, height: 1.3),
                            children: [
                              TextSpan(
                                text: leaderName,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const TextSpan(text: ' konvoyuna\nkatılmak üzeresin'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(trUpper(c.name), style: MC.display(72, color: MC.asphalt, height: 0.9)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    decoration: BoxDecoration(
                      color: MC.asphalt,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        _row('Sürücü', '${c.members.length} kişi', divider: true),
                        _row('Kod', prettyCode(c.code ?? ''), divider: true, yellow: true),
                        _row('Durum', c.started ? 'Yolda' : 'Toplanıyor'),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 24),
                  BigButton(
                    label: 'KATIL',
                    bg: MC.asphalt,
                    fg: MC.yellow,
                    height: 84,
                    fontSize: 32,
                    trailing: const Icon(Icons.check_rounded, color: MC.yellow, size: 32),
                    onTap: _accept,
                  ),
                  const SizedBox(height: 12),
                  BigButton(
                    label: 'ŞİMDİ DEĞİL',
                    outline: true,
                    fg: MC.asphalt,
                    height: 56,
                    fontSize: 20,
                    center: true,
                    onTap: _decline,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool divider = false, bool yellow = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: divider ? const Border(bottom: BorderSide(color: Color(0xFF2E2F33))) : null,
      ),
      child: Row(
        children: [
          Text(label, style: MC.body(15, color: MC.grey)),
          const Spacer(),
          Text(
            value,
            style: yellow
                ? MC.display(20, color: MC.yellow)
                : MC.body(16, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
