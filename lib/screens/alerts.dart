import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/convoy.dart';
import '../core/music.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'navigation_screen.dart';

class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.controller,
    required this.seconds,
    required this.fg,
    required this.track,
  });

  final AnimationController controller;
  final int seconds;
  final Color fg;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final left = 1 - controller.value;
        return Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: left,
                  minHeight: 8,
                  color: fg,
                  backgroundColor: track,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text('${(seconds * left).ceil()} sn', style: MC.display(16, color: fg)),
          ],
        );
      },
    );
  }
}

Future<void> _call(BuildContext context, String number) async {
  final clean = number.replaceAll(RegExp(r'[^0-9+]'), '');
  if (clean.isEmpty) {
    showInfo(context, 'Bu kişi telefon numarası eklememiş.');
    return;
  }
  final ok = await launchUrl(Uri(scheme: 'tel', path: clean)).catchError((_) => false);
  if (!ok && context.mounted) showInfo(context, 'Arama başlatılamadı.');
}

// ───────────────────────────── MOLA ─────────────────────────────

/// Ekipten biri mola istediğinde herkesin ekranına gelir: sesli, 5 sn.
class BreakAlertScreen extends StatefulWidget {
  const BreakAlertScreen({super.key, required this.alert});

  final ConvoyAlert alert;

  @override
  State<BreakAlertScreen> createState() => _BreakAlertScreenState();
}

class _BreakAlertScreenState extends State<BreakAlertScreen> with SingleTickerProviderStateMixin {
  static const _seconds = 5;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _seconds),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    AlertSound.play('assets/sounds/mola.wav');
    _c.forward().whenComplete(() {
      if (mounted && _c.value >= 1) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.alert;
    return Scaffold(
      backgroundColor: MC.yellow,
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('MOLA İSTEĞİ', style: MC.label(15, color: MC.asphalt)),
                  const Spacer(),
                  const StatusPill(text: 'SESLİ UYARI', color: MC.yellow, bg: MC.asphalt, dot: false),
                ],
              ),
              const SizedBox(height: 40),
              Center(
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: const BoxDecoration(color: MC.asphalt, shape: BoxShape.circle),
                  child: const Icon(Icons.coffee_rounded, color: MC.yellow, size: 64),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                '${trUpper(a.name)}\nMOLA\nİSTİYOR',
                textAlign: TextAlign.center,
                style: MC.display(72, color: MC.asphalt, height: 0.9),
              ),
              const SizedBox(height: 24),
              Text(
                'Uygun bir yerde kenara çekin.',
                textAlign: TextAlign.center,
                style: MC.body(16, color: MC.asphalt, weight: FontWeight.w600),
              ),
              const Spacer(),
              const SizedBox(height: 16),
              BigButton(
                label: 'TAMAM',
                bg: MC.asphalt,
                fg: MC.yellow,
                height: 72,
                fontSize: 26,
                center: true,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              _Countdown(
                controller: _c,
                seconds: _seconds,
                fg: MC.asphalt,
                track: const Color(0x2E17181A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── ACİL ─────────────────────────────

/// Ekipten biri acil durum bildirdiğinde: siren, konum, arama. 15 sn sonra şeride döner.
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key, required this.alert});

  final ConvoyAlert alert;

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> with SingleTickerProviderStateMixin {
  static const _seconds = 15;
  bool _alarmOn = true;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _seconds),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    AlertSound.play('assets/sounds/acil.wav', loop: true);
    _c.forward().whenComplete(() {
      if (mounted && _c.value >= 1) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    AlertSound.stop();
    final a = widget.alert;
    Future.microtask(() => Convoy.i.showEmergencyBanner(a));
    super.dispose();
  }

  void _stopAlarm() {
    if (!_alarmOn) return;
    AlertSound.stop();
    setState(() => _alarmOn = false);
  }

  String _where() {
    final a = widget.alert;
    if (a.pos == null) return 'Konum paylaşılmadı';
    final me = Convoy.i.myPos;
    if (me == null) return '${a.pos!.latitude.toStringAsFixed(4)}, ${a.pos!.longitude.toStringAsFixed(4)}';
    const d = Distance();
    final m = d.as(LengthUnit.Meter, me, a.pos!);
    return m < 1000 ? '${(m / 10).round() * 10} m uzakta' : '${(m / 1000).toStringAsFixed(1)} km uzakta';
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.alert;
    String two(int v) => v.toString().padLeft(2, '0');
    return Scaffold(
      backgroundColor: MC.red,
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('ACİL DURUM', style: MC.label(15, color: Colors.white)),
                  const Spacer(),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _stopAlarm,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _alarmOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                              color: MC.red,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(_alarmOn ? 'ALARMI SUSTUR' : 'ALARM SUSTU',
                                style: MC.display(14, color: MC.red)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Color(0x38FFFFFF), spreadRadius: 10)],
                    ),
                    child: Text(a.name.isEmpty ? '?' : a.name.substring(0, 1).toUpperCase(),
                        style: MC.display(40, color: MC.red)),
                  ),
                  const SizedBox(width: 20),
                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 64),
                ],
              ),
              const SizedBox(height: 24),
              Text('${trUpper(a.name)}\nYARDIM\nİSTİYOR',
                  style: MC.display(76, color: Colors.white, height: 0.88)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x38000000),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    _infoRow('Konum', _where(), divider: true),
                    _infoRow('Saat', '${two(a.at.hour)}:${two(a.at.minute)}'),
                  ],
                ),
              ),
              const Spacer(),
              const SizedBox(height: 16),
              BigButton(
                label: a.phone.isEmpty ? 'NUMARASI YOK' : 'ARA · ${trUpper(a.name)}',
                bg: Colors.white,
                fg: MC.red,
                height: 72,
                fontSize: 26,
                center: true,
                onTap: () => _call(context, a.phone),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      label: 'KONUMA GİT',
                      outline: true,
                      fg: Colors.white,
                      height: 60,
                      fontSize: 20,
                      center: true,
                      onTap: a.pos == null
                          ? null
                          : () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                              builder: (_) => NavigationScreen(focus: a.pos, focusName: a.name))),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BigButton(
                      label: '112\'Yİ ARA',
                      outline: true,
                      fg: Colors.white,
                      height: 60,
                      fontSize: 20,
                      center: true,
                      onTap: () => _call(context, '112'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Countdown(
                controller: _c,
                seconds: _seconds,
                fg: Colors.white,
                track: const Color(0x40FFFFFF),
              ),
              const SizedBox(height: 6),
              Text('15 sn sonra üstte kırmızı şerit olarak kalır',
                  style: MC.body(13, color: MC.redSoft)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String k, String v, {bool divider = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: divider ? const Border(bottom: BorderSide(color: Color(0x33FFFFFF))) : null,
      ),
      child: Row(
        children: [
          Text(k, style: MC.body(15, color: MC.redSoft)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                style: MC.body(16, color: Colors.white, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
