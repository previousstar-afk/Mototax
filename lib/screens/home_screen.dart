import 'package:flutter/material.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'invite_screen.dart';
import 'lobby_screen.dart';
import 'profile_screen.dart';
import 'ride_screen.dart';

/// Açılış ekranı: konvoy kur ya da kodla katıl.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _busy = false;

  Future<void> _create() async {
    final name = await askText(
      context,
      title: 'KONVOYUN ADI',
      confirm: 'KUR',
      hint: 'Örn. Ege Turu',
    );
    if (name == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await Convoy.i.create(name.isEmpty ? '${Profile.me.name} konvoyu' : name);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LobbyScreen()));
    } catch (e) {
      if (mounted) showInfo(context, _clean(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    final code = await askText(
      context,
      title: 'KONVOYA KATIL',
      confirm: 'BUL',
      label: 'Konvoy kodu',
      hint: 'ABC·123',
      style: MC.display(32, color: MC.yellow),
      upperCase: true,
    );
    if (code == null || code.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      await Convoy.i.find(code);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InviteScreen()));
    } catch (e) {
      if (mounted) showInfo(context, _clean(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _resume() {
    final c = Convoy.i;
    final page = c.started ? const RideScreen() : const LobbyScreen();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(child: Opacity(opacity: 0.14, child: DashedLane(dash: 48, gap: 40))),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: Convoy.i,
              builder: (context, _) {
                final inConvoy = Convoy.i.active && Convoy.i.joined;
                return FillScroll(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const MotoLogo(size: 36),
                          const SizedBox(width: 10),
                          const MotoWordmark(size: 26),
                          const Spacer(),
                          Semantics(
                            button: true,
                            label: 'Profil',
                            child: GestureDetector(
                              onTap: () async {
                                await Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const ProfileScreen()));
                                if (mounted) setState(() {});
                              },
                              child: Avatar(Profile.me.letter, size: 44, ring: MC.line),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 44),
                      Text('MERHABA ${trUpper(Profile.me.name)}',
                          style: MC.label(15, color: MC.yellow)),
                      const SizedBox(height: 8),
                      Text('YOL\nSENİ\nBEKLİYOR.', style: MC.display(64, height: 0.92)),
                      const SizedBox(height: 32),
                      const _IntercomHint(),
                      const Spacer(),
                      const SizedBox(height: 24),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: Center(child: CircularProgressIndicator(color: MC.yellow)),
                        ),
                      if (inConvoy) ...[
                        BigButton(
                          label: 'KONVOYA DÖN',
                          trailing: Text(Convoy.i.name,
                              style: MC.body(14, color: MC.asphalt, weight: FontWeight.w600)),
                          onTap: _resume,
                        ),
                      ] else ...[
                        BigButton(
                          label: 'KONVOY KUR',
                          trailing:
                              const Icon(Icons.arrow_forward_rounded, color: MC.asphalt, size: 30),
                          onTap: _busy ? null : _create,
                        ),
                        const SizedBox(height: 12),
                        BigButton(
                          label: 'KONVOYA KATIL',
                          outline: true,
                          fg: MC.white,
                          fill: MC.asphalt,
                          trailing: Text('kod ile', style: MC.body(14, color: MC.grey)),
                          onTap: _busy ? null : _join,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _IntercomHint extends StatelessWidget {
  const _IntercomHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: MC.card, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF2E3B1F),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.headphones_rounded, color: MC.green, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Intercomunu telefonunun Bluetooth ayarından bağla. Konvoydaki konuşmalar oraya gelir.',
              style: MC.body(14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');
