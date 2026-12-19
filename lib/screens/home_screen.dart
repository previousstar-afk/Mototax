import 'package:flutter/material.dart';

import '../demo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'invite_screen.dart';
import 'lobby_screen.dart';

/// 1 · Kaskını bağla — açılış ekranı.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _join(BuildContext context) async {
    final code = await askText(
      context,
      title: 'KONVOYA KATIL',
      confirm: 'KATIL',
      label: 'Konvoy kodu',
      hint: 'K7·42',
      style: MC.display(32, color: MC.yellow),
      upperCase: true,
    );
    if (code == null || code.isEmpty || !context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InviteScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Ortadan geçen soluk yol şeridi
          const Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Opacity(
                opacity: 0.14,
                child: DashedLane(dash: 48, gap: 40),
              ),
            ),
          ),
          SafeArea(
            child: FillScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const MotoLogo(size: 36),
                      const SizedBox(width: 10),
                      const MotoWordmark(size: 26),
                      const Spacer(),
                      Avatar(
                        Demo.me.letter,
                        size: 44,
                        bg: MC.card,
                        ring: MC.line,
                      ),
                    ],
                  ),
                  const SizedBox(height: 44),
                  Text('MERHABA ${trUpper(Demo.me.name)}', style: MC.label(15, color: MC.yellow)),
                  const SizedBox(height: 8),
                  Text('YOL\nSENİ\nBEKLİYOR.', style: MC.display(64, height: 0.92)),
                  const SizedBox(height: 36),
                  _IntercomCard(device: Demo.me.device),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Kaskını telefonunun Bluetooth ayarından bağla, ses otomatik buraya gelir.',
                      style: MC.body(13, color: MC.grey),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 24),
                  BigButton(
                    label: 'KONVOY KUR',
                    trailing: const Icon(Icons.arrow_forward_rounded, color: MC.asphalt, size: 30),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const LobbyScreen())),
                  ),
                  const SizedBox(height: 12),
                  BigButton(
                    label: 'KONVOYA KATIL',
                    outline: true,
                    fg: MC.white,
                    trailing: Text('kod ile', style: MC.body(14, color: MC.grey)),
                    onTap: () => _join(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntercomCard extends StatelessWidget {
  const _IntercomCard({required this.device});

  final String device;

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Intercom', style: MC.body(13, color: MC.grey)),
                Text(device, style: MC.body(18, weight: FontWeight.w600)),
              ],
            ),
          ),
          const StatusPill(text: 'BAĞLI', color: MC.green),
        ],
      ),
    );
  }
}
