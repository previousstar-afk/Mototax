import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../demo.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ride_screen.dart';
import 'route_plan_screen.dart';

/// 2 · Konvoy kur — lider konvoyu açar, kodu paylaşır, ekibi bekler.
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _filizReady = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Örnek: Filiz birkaç saniye sonra daveti kabul ediyor.
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _filizReady = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _invite() {
    Clipboard.setData(const ClipboardData(
      text: 'MotoCall konvoyuma katıl! Konvoy: Ege Turu · Kod: ${Demo.convoyCode}',
    ));
    showInfo(context, 'Davet mesajı kopyalandı. WhatsApp\'tan gönderebilirsin.');
  }

  void _start() {
    AppState.i.startRide();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RideScreen()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BackHeader(title: 'YENİ KONVOY'),
              const SizedBox(height: 24),
              Text(Demo.convoyName, style: MC.display(48, height: 0.95)),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const KmStone(code: Demo.convoyCode),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Arkadaşların bu kodu girer ya da davetini kabul eder.',
                          style: MC.body(14, color: MC.grey),
                        ),
                        const SizedBox(height: 10),
                        BigButton(
                          label: 'DAVET ET',
                          bg: MC.card,
                          fg: MC.white,
                          height: 52,
                          fontSize: 18,
                          center: true,
                          onTap: _invite,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Text('KONVOY SIRASI', style: MC.label(15)),
                  const Spacer(),
                  Text('${_filizReady ? 2 : 1} / 15 hazır', style: MC.body(13, color: MC.grey)),
                ],
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 17),
                    child: DashedLane(dash: 22, gap: 12),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        _RiderRow(
                          rider: Demo.ahmet,
                          subtitle: 'Lider · ${Demo.ahmet.device}',
                          status: 'HAZIR',
                          statusColor: MC.green,
                          pending: false,
                        ),
                        const SizedBox(height: 10),
                        _RiderRow(
                          rider: Demo.filiz,
                          subtitle: _filizReady ? Demo.filiz.device : 'Davet gönderildi',
                          status: _filizReady ? 'HAZIR' : 'BEKLİYOR',
                          statusColor: _filizReady ? MC.green : MC.orange,
                          pending: !_filizReady,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ),
              const SizedBox(height: 20),
              BigButton(
                label: 'ROTA BELİRLE',
                outline: true,
                fg: MC.white,
                height: 60,
                fontSize: 22,
                trailing: const Icon(Icons.route_rounded, color: MC.white),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RoutePlanScreen()),
                ),
              ),
              const Spacer(),
              const SizedBox(height: 20),
              BigButton(
                label: 'YOLA ÇIK',
                trailing: const Icon(Icons.arrow_forward_rounded, color: MC.asphalt, size: 30),
                onTap: _start,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RiderRow extends StatelessWidget {
  const _RiderRow({
    required this.rider,
    required this.subtitle,
    required this.status,
    required this.statusColor,
    required this.pending,
  });

  final Rider rider;
  final String subtitle;
  final String status;
  final Color statusColor;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: pending ? Colors.transparent : MC.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pending ? MC.line : MC.card, width: 2),
      ),
      child: Row(
        children: [
          Avatar(rider.letter, bg: pending ? MC.road : rider.bg, fg: pending ? MC.white : rider.fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rider.name, style: MC.body(17, weight: FontWeight.w600)),
                Text(subtitle, style: MC.body(13, color: MC.grey)),
              ],
            ),
          ),
          Text(status, style: MC.label(14, color: statusColor, spacing: 1)),
        ],
      ),
    );
  }
}
