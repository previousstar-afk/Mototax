import 'package:flutter/material.dart';

import '../demo.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 7 · Ortak müzik — lider listeyi seçer, isteyen katılır, herkes kendi sesini ayarlar.
class MusicScreen extends StatelessWidget {
  const MusicScreen({super.key});

  /// Bu seviyenin üstü konuşmayı bastırabilir (kırmızı çizgi).
  static const _talkLimit = 75;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppState.i,
          builder: (context, _) {
            final s = AppState.i;
            return FillScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BackHeader(title: 'ORTAK MÜZİK'),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const _Cover(),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.musicJoined ? 'Sen paylaşıyorsun · Spotify' : 'Paylaşım kapalı',
                              style: MC.body(13, color: MC.grey),
                            ),
                            const SizedBox(height: 4),
                            Text('[ŞARKI ADI]', style: MC.display(32)),
                            Text('[Sanatçı]', style: MC.body(15, color: MC.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: const LinearProgressIndicator(
                      value: 0.43,
                      minHeight: 6,
                      color: MC.yellow,
                      backgroundColor: Color(0xFF2E2F33),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('1:42', style: MC.body(12, color: MC.grey)),
                      const Spacer(),
                      Text('3:58', style: MC.body(12, color: MC.grey)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Listeners(joined: s.musicJoined),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: Text('MÜZİK SESİ · SADECE SENDE', style: MC.label(15))),
                      Text('%${s.musicVolume}', style: MC.display(22, color: MC.yellow)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _StepButton(
                        text: '−',
                        label: 'Müziği kıs',
                        onTap: () => s.changeVolume(-10),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _VolumeBar(value: s.musicVolume, limit: _talkLimit)),
                      const SizedBox(width: 12),
                      _StepButton(
                        text: '+',
                        label: 'Müziği aç',
                        onTap: () => s.changeVolume(10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.musicVolume > _talkLimit
                        ? 'Ses çok açık: konuşmalar duyulmayabilir.'
                        : 'Kırmızı çizginin üstü konuşmayı bastırabilir.',
                    style: MC.body(
                      13,
                      color: s.musicVolume > _talkLimit ? MC.orange : MC.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Toggle(value: s.voiceFirst, onTap: s.toggleVoiceFirst),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: MC.grey, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Listeyi lider seçer, şarkı herkesin telefonunda aynı anda çalar. '
                          'Ekipten isteyen katılır, istemeyen çıkar; herkes kendi sesini ayarlar.',
                          style: MC.body(13, color: MC.grey, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(height: 16),
                  s.musicJoined
                      ? BigButton(
                          label: 'PAYLAŞIMI DURDUR',
                          outline: true,
                          fg: MC.white,
                          height: 68,
                          fontSize: 24,
                          center: true,
                          onTap: () => s.setMusicJoined(false),
                        )
                      : BigButton(
                          label: 'MÜZİĞİ PAYLAŞ',
                          height: 68,
                          fontSize: 24,
                          center: true,
                          onTap: () => s.setMusicJoined(true),
                        ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      height: 108,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: MC.yellow, borderRadius: BorderRadius.circular(18)),
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            bottom: 0,
            left: 50,
            child: DashedLane(color: MC.asphalt, thickness: 8, dash: 16, gap: 12),
          ),
          Positioned(
            left: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: MC.asphalt,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('EGE TURU', style: MC.display(13, color: MC.yellow, spacing: 2)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Listeners extends StatelessWidget {
  const _Listeners({required this.joined});

  final bool joined;

  @override
  Widget build(BuildContext context) {
    final people = joined ? [Demo.ahmet, Demo.filiz, Demo.mert] : [Demo.ahmet];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: MC.card, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          SizedBox(
            width: 30.0 + (people.length - 1) * 22,
            height: 30,
            child: Stack(
              children: [
                for (var i = 0; i < people.length; i++)
                  Positioned(
                    left: i * 22.0,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: MC.card, width: 2),
                      ),
                      child: Avatar(people[i].letter,
                          size: 26, bg: people[i].bg, fg: people[i].fg),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              joined ? 'Sen, Filiz ve Mert dinliyorsunuz' : 'Şu an kimse dinlemiyor',
              style: MC.body(14),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.text, required this.label, required this.onTap});

  final String text;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: MC.card,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(child: Text(text, style: MC.display(34))),
          ),
        ),
      ),
    );
  }
}

class _VolumeBar extends StatelessWidget {
  const _VolumeBar({required this.value, required this.limit});

  final int value;
  final int limit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 64,
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: MC.card)),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value / 100,
                child: ColoredBox(color: value > limit ? MC.orange : MC.yellow),
              ),
            ),
            Positioned.fill(
              child: Align(
                alignment: Alignment(limit / 50 - 1, 0),
                child: Container(width: 2, height: 44, color: MC.red),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Konuşma öncelikli" anahtarı (eldivenle basılabilecek büyüklükte).
class _Toggle extends StatelessWidget {
  const _Toggle({required this.value, required this.onTap});

  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: 'Konuşma öncelikli',
      child: Material(
        color: MC.card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Konuşma öncelikli', style: MC.body(16, weight: FontWeight.w600)),
                      Text('Biri konuşunca müzik kendiliğinden kısılır',
                          style: MC.body(13, color: MC.grey)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 52,
                  height: 30,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: value ? MC.yellow : MC.line,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 180),
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(color: MC.asphalt, shape: BoxShape.circle),
                    ),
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
