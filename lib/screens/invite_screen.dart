import 'package:flutter/material.dart';

import '../demo.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ride_screen.dart';

/// 3 · Davet — konvoya çağrılan kişinin gördüğü ekran.
class InviteScreen extends StatelessWidget {
  const InviteScreen({super.key});

  void _accept(BuildContext context) {
    AppState.i.startRide();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RideScreen()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MC.yellow,
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('KONVOY DAVETİ', style: MC.label(15, color: MC.asphalt)),
              const SizedBox(height: 36),
              Row(
                children: [
                  Avatar(Demo.ahmet.letter, size: 64, bg: MC.asphalt, fg: MC.yellow),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: MC.body(18, color: MC.asphalt, height: 1.3),
                        children: [
                          TextSpan(
                            text: Demo.ahmet.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const TextSpan(text: ' seni\nkonvoyuna çağırıyor'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text('EGE\nTURU', style: MC.display(84, color: MC.asphalt, height: 0.88)),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                  color: MC.asphalt,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    _row('Sürücü', Text('2 kişi', style: MC.body(16, weight: FontWeight.w600)),
                        divider: true),
                    _row('Kod', Text(Demo.convoyCode, style: MC.display(20, color: MC.yellow)),
                        divider: true),
                    _row(
                      'Senin intercom',
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_rounded, color: MC.green, size: 18),
                          const SizedBox(width: 6),
                          Text(Demo.filiz.device,
                              style: MC.body(16, color: MC.green, weight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const SizedBox(height: 24),
              BigButton(
                label: 'KABUL ET',
                bg: MC.asphalt,
                fg: MC.yellow,
                height: 84,
                fontSize: 32,
                trailing: const Icon(Icons.check_rounded, color: MC.yellow, size: 32),
                onTap: () => _accept(context),
              ),
              const SizedBox(height: 12),
              BigButton(
                label: 'ŞİMDİ DEĞİL',
                outline: true,
                fg: MC.asphalt,
                height: 56,
                fontSize: 20,
                center: true,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, Widget value, {bool divider = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: divider ? const Border(bottom: BorderSide(color: Color(0xFF2E2F33))) : null,
      ),
      child: Row(
        children: [
          Text(label, style: MC.body(15, color: MC.grey)),
          const Spacer(),
          value,
        ],
      ),
    );
  }
}
