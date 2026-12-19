import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../demo.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Mola isteği uyarısını tam ekran açar (5 sn sonra kendiliğinden kapanır).
Future<void> showBreakAlert(BuildContext context, String who) {
  return Navigator.of(context).push(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => BreakAlertScreen(who: who)),
  );
}

/// Acil durum uyarısını tam ekran açar (15 sn sonra kırmızı şeride dönüşür).
Future<void> showEmergency(BuildContext context, String who) {
  return Navigator.of(context).push(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => EmergencyScreen(who: who)),
  );
}

/// 1. adımda uyarılar bu telefonda önizleme olarak gösteriliyor.
class _PreviewTag extends StatelessWidget {
  const _PreviewTag({required this.fg, required this.bg});

  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text('ÖNİZLEME · ekibin göreceği ekran', style: MC.label(12, color: fg, spacing: 1)),
    );
  }
}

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

// ───────────────────────────── MOLA ─────────────────────────────

class BreakAlertScreen extends StatefulWidget {
  const BreakAlertScreen({super.key, required this.who});

  final String who;

  @override
  State<BreakAlertScreen> createState() => _BreakAlertScreenState();
}

class _BreakAlertScreenState extends State<BreakAlertScreen>
    with SingleTickerProviderStateMixin {
  static const _seconds = 5;
  final _player = AudioPlayer();
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _seconds),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _player.play(AssetSource('sounds/mola.wav'));
    _c.forward().whenComplete(() {
      if (mounted && _c.value >= 1) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MC.yellow,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 22,
            child: CustomPaint(painter: _HazardPainter()),
          ),
          SafeArea(
            child: FillScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('MOLA İSTEĞİ', style: MC.label(15, color: MC.asphalt)),
                      const Spacer(),
                      const StatusPill(
                        text: 'SESLİ UYARI',
                        color: MC.yellow,
                        bg: MC.asphalt,
                        dot: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: _PreviewTag(fg: MC.asphalt, bg: Color(0x2917181A)),
                  ),
                  const SizedBox(height: 32),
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
                    '${trUpper(widget.who)}\nMOLA\nİSTİYOR',
                    textAlign: TextAlign.center,
                    style: MC.display(76, color: MC.asphalt, height: 0.9),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: MC.asphalt,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.place_rounded, color: MC.yellow, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Rotadaki en yakın durak',
                                  style: MC.body(13, color: MC.grey)),
                              Text('Akaryakıt istasyonu · 3 km ileride',
                                  style: MC.body(16, weight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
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
                  const SizedBox(height: 6),
                  Text('5 saniye sonra kendiliğinden kapanır',
                      style: MC.body(13, color: MC.asphalt)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HazardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = MC.asphalt;
    const w = 22.0;
    for (double x = -size.height; x < size.width + size.height; x += w * 2) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + w, size.height)
        ..lineTo(x + w + size.height, 0)
        ..lineTo(x + size.height, 0)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ───────────────────────────── ACİL ─────────────────────────────

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key, required this.who});

  final String who;

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen>
    with SingleTickerProviderStateMixin {
  static const _seconds = 15;
  final _player = AudioPlayer();
  bool _alarmOn = true;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _seconds),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _player.setReleaseMode(ReleaseMode.loop);
    _player.play(AssetSource('sounds/acil.wav'));
    _c.forward().whenComplete(() {
      if (mounted && _c.value >= 1) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _player.dispose();
    // Ekran kapanınca uyarı, sürüş ekranlarının üstünde kırmızı şerit olarak kalsın.
    final who = widget.who;
    Future.microtask(() => AppState.i.setEmergency(who));
    super.dispose();
  }

  void _stopAlarm() {
    if (!_alarmOn) return;
    _player.stop();
    setState(() => _alarmOn = false);
  }

  Future<void> _call(String number) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok && mounted) showInfo(context, 'Arama başlatılamadı.');
  }

  @override
  Widget build(BuildContext context) {
    final isMe = widget.who == Demo.me.name;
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
                            Text(
                              _alarmOn ? 'ALARMI SUSTUR' : 'ALARM SUSTU',
                              style: MC.display(14, color: MC.red),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: _PreviewTag(fg: Colors.white, bg: Color(0x38000000)),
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
                    child: Text(widget.who.substring(0, 1), style: MC.display(40, color: MC.red)),
                  ),
                  const SizedBox(width: 20),
                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 64),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                '${trUpper(widget.who)}\nYARDIM\nİSTİYOR',
                style: MC.display(80, color: Colors.white, height: 0.88),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x38000000),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    _infoRow('Konum', 'D300 · 1,2 km geride', divider: true),
                    _infoRow('Mesaj', 'Tüm ekibe gitti · ${_now()}'),
                  ],
                ),
              ),
              const Spacer(),
              const SizedBox(height: 16),
              BigButton(
                label: '${trUpper(widget.who)}\'İ ARA',
                bg: Colors.white,
                fg: MC.red,
                height: 72,
                fontSize: 26,
                center: true,
                trailing: null,
                onTap: isMe
                    ? () => showInfo(context, 'Önizleme: ekipten biri seni arayacak.')
                    : () => showInfo(context, 'Arama 2. adımda telefon numarasıyla çalışacak.'),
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
                      onTap: () => Navigator.of(context).maybePop(),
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
                      onTap: () => _call('112'),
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

  static String _now() {
    final t = TimeOfDay.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  Widget _infoRow(String k, String v, {bool divider = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: Color(0x33FFFFFF)))
            : null,
      ),
      child: Row(
        children: [
          Text(k, style: MC.body(15, color: MC.redSoft)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: MC.body(16, color: Colors.white, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
