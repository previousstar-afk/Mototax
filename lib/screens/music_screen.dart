import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/convoy.dart';
import '../core/music.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Ortak müzik: lider radyo kanalı seçer, isteyen katılır, herkes kendi sesini ayarlar.
class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  static const _talkLimit = 0.75;
  final _search = TextEditingController();
  Timer? _debounce;
  List<Station> _stations = [];
  final Map<String, bool> _alive = {}; // kanal adresi → yayın var mı
  bool _loading = false;
  String? _error;
  int _q = 0;

  @override
  void initState() {
    super.initState();
    if (Convoy.i.amLeader) _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final id = ++_q;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await searchStations(q);
      if (!mounted || id != _q) return;
      setState(() {
        _stations = s;
        if (s.isEmpty) _error = 'Kanal bulunamadı.';
      });
      _checkAll(s, id);
    } catch (e) {
      if (!mounted || id != _q) return;
      setState(() => _error = 'Radyo listesi alınamadı. İnternetini kontrol et.');
    } finally {
      if (mounted && id == _q) setState(() => _loading = false);
    }
  }

  /// Kanalları arka planda dener; yayını olmayanları sona alır.
  Future<void> _checkAll(List<Station> list, int id) async {
    for (var i = 0; i < list.length; i += 8) {
      final batch = list.skip(i).take(8).toList();
      final results = await Future.wait(batch.map(checkStation));
      if (!mounted || id != _q) return;
      setState(() {
        for (var k = 0; k < batch.length; k++) {
          _alive[batch[k].url] = results[k];
        }
        _stations.sort((a, b) {
          int rank(Station s) => _alive[s.url] == false ? 1 : 0;
          return rank(a) - rank(b);
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Convoy.i,
          builder: (context, _) {
            final c = Convoy.i;
            final leader = c.amLeader;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BackHeader(title: 'ORTAK MÜZİK'),
                  const SizedBox(height: 16),
                  _nowPlaying(c),
                  if (c.musicError != null) ...[
                    const SizedBox(height: 10),
                    WarningBox(text: c.musicError!),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: Text('MÜZİK SESİ · SADECE SENDE', style: MC.label(14))),
                      Text('%${(c.musicVolume * 100).round()}',
                          style: MC.display(22, color: MC.yellow)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StepButton(
                        text: '−',
                        label: 'Müziği kıs',
                        onTap: () => c.setMusicVolume(c.musicVolume - 0.1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: _VolumeBar(value: c.musicVolume, limit: _talkLimit)),
                      const SizedBox(width: 10),
                      _StepButton(
                        text: '+',
                        label: 'Müziği aç',
                        onTap: () => c.setMusicVolume(c.musicVolume + 0.1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.musicVolume > _talkLimit
                        ? 'Ses çok açık: konuşmalar duyulmayabilir.'
                        : 'Kırmızı çizginin üstü konuşmayı bastırabilir.',
                    style: MC.body(12, color: c.musicVolume > _talkLimit ? MC.orange : MC.grey),
                  ),
                  const SizedBox(height: 12),
                  _Toggle(
                    title: 'Konuşma öncelikli',
                    subtitle: c.ducked
                        ? 'Biri konuşuyor, müzik kısıldı'
                        : 'Biri konuşunca müzik kendiliğinden kısılır',
                    value: c.voiceFirst,
                    onTap: c.toggleVoiceFirst,
                  ),
                  const SizedBox(height: 12),
                  if (leader) ...[
                    Text('KANAL SEÇ · LİDER', style: MC.label(14)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _search,
                      style: MC.body(16),
                      textInputAction: TextInputAction.search,
                      onChanged: (v) {
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 500), () => _load(v));
                      },
                      onSubmitted: _load,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Radyo ara (boş: Türkiye\'nin popülerleri)',
                        prefixIcon: const Icon(Icons.search_rounded, color: MC.grey),
                        filled: true,
                        fillColor: MC.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(child: _stationList(c)),
                  ] else ...[
                    const Spacer(),
                    if (c.musicOn)
                      c.musicJoined
                          ? BigButton(
                              label: 'MÜZİKTEN ÇIK',
                              outline: true,
                              fg: MC.white,
                              height: 68,
                              fontSize: 24,
                              center: true,
                              onTap: () => c.setMusicJoined(false),
                            )
                          : BigButton(
                              label: 'MÜZİĞE KATIL',
                              height: 68,
                              fontSize: 24,
                              center: true,
                              onTap: () => c.setMusicJoined(true),
                            )
                    else
                      Text('Lider müzik açınca burada katılabilirsin.',
                          textAlign: TextAlign.center, style: MC.body(14, color: MC.grey)),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _nowPlaying(Convoy c) {
    final s = c.station;
    final on = c.musicOn && s != null;
    final stName = s?.name ?? '';
    final stTags = s?.tags ?? '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: MC.card, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const _Cover(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  on ? '${c.leader?.name ?? 'Lider'} paylaşıyor' : 'Müzik kapalı',
                  style: MC.body(13, color: MC.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  on ? stName : (c.amLeader ? 'Aşağıdan bir kanal seç' : 'Lider henüz açmadı'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MC.display(24, height: 1),
                ),
                if (on && stTags.isNotEmpty)
                  Text(stTags,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MC.body(12, color: MC.grey)),
                const SizedBox(height: 6),
                StreamBuilder(
                  stream: c.musicState,
                  builder: (context, snap) {
                    final st = snap.data;
                    String text = 'Çalmıyor';
                    if (st is PlayerState) {
                      if (st.processingState == ProcessingState.loading ||
                          st.processingState == ProcessingState.buffering) {
                        text = 'Yükleniyor…';
                      } else if (st.playing && st.processingState == ProcessingState.ready) {
                        text = c.ducked ? 'Çalıyor · kısık' : 'Çalıyor';
                      }
                    }
                    return Text(text, style: MC.label(13, color: MC.yellow, spacing: 1));
                  },
                ),
              ],
            ),
          ),
          if (c.amLeader && c.musicOn)
            IconButton(
              tooltip: 'Paylaşımı durdur',
              onPressed: c.stopSharingMusic,
              icon: const Icon(Icons.stop_circle_rounded, color: MC.white, size: 36),
            ),
        ],
      ),
    );
  }

  Widget _stationList(Convoy c) {
    if (_loading && _stations.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: MC.yellow));
    }
    if (_error != null && _stations.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: MC.body(14, color: MC.grey)),
            TextButton(
              onPressed: () => _load(_search.text),
              child: Text('TEKRAR DENE', style: MC.display(16, color: MC.yellow)),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      itemCount: _stations.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: MC.card),
      itemBuilder: (_, i) {
        final s = _stations[i];
        final current = c.musicOn && c.station?.url == s.url;
        final alive = _alive[s.url];
        final tags = alive == false
            ? 'yayın yok'
            : (alive == null ? 'kontrol ediliyor… ${s.tags}' : s.tags);
        return ListTile(
          enabled: alive != false,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(current ? Icons.graphic_eq_rounded : Icons.radio_rounded,
              color: current ? MC.yellow : MC.grey),
          title: Text(s.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MC.body(15, weight: FontWeight.w600, color: current ? MC.yellow : MC.white)),
          subtitle: tags.trim().isEmpty
              ? null
              : Text(tags,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MC.body(12, color: alive == false ? MC.orange : MC.grey)),
          onTap: alive == false ? null : () => c.shareMusic(s),
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: MC.yellow, borderRadius: BorderRadius.circular(16)),
      child: const Stack(
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            left: 38,
            child: DashedLane(color: MC.asphalt, thickness: 8, dash: 14, gap: 10),
          ),
          Center(child: Icon(Icons.radio_rounded, color: MC.asphalt, size: 30)),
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
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 60,
            height: 60,
            child: Center(child: Text(text, style: MC.display(32))),
          ),
        ),
      ),
    );
  }
}

class _VolumeBar extends StatelessWidget {
  const _VolumeBar({required this.value, required this.limit});

  final double value;
  final double limit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 60,
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: MC.card)),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value.clamp(0.0, 1.0),
                child: ColoredBox(color: value > limit ? MC.orange : MC.yellow),
              ),
            ),
            Positioned.fill(
              child: Align(
                alignment: Alignment(limit * 2 - 1, 0),
                child: Container(width: 2, height: 40, color: MC.red),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: title,
      child: Material(
        color: MC.card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: MC.body(16, weight: FontWeight.w600)),
                      Text(subtitle, style: MC.body(13, color: MC.grey)),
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
