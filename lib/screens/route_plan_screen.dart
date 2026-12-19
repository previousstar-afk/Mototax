import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/road_map.dart';
import 'navigation_screen.dart';
import 'ride_screen.dart';

class _Stop {
  _Stop(this.kind, this.name, [this.extra]);

  final String kind;
  final String name;
  final String? extra;
}

/// 5 · Rota belirle — sadece lider kullanır.
class RoutePlanScreen extends StatefulWidget {
  const RoutePlanScreen({super.key});

  @override
  State<RoutePlanScreen> createState() => _RoutePlanScreenState();
}

class _RoutePlanScreenState extends State<RoutePlanScreen> {
  final List<_Stop> _stops = [
    _Stop('Çıkış', 'Alsancak, İzmir'),
    _Stop('Mola', 'Urla İskele', '20 DK'),
    _Stop('Varış', 'Çeşme Marina'),
  ];

  final Map<String, bool> _options = {
    'Virajlı yollar': true,
    'Otoyoldan kaçın': true,
    'Gişesiz': false,
  };

  Future<void> _addStop() async {
    final name = await askText(
      context,
      title: 'DURAK EKLE',
      confirm: 'EKLE',
      hint: 'Örn. Seferihisar',
    );
    if (name == null || name.isEmpty || !mounted) return;
    setState(() => _stops.insert(_stops.length - 1, _Stop('Mola', name, '15 DK')));
  }

  void _send() {
    AppState.i.shareRoute();
    final nav = Navigator.of(context);
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RideScreen()),
      (route) => route.isFirst,
    );
    nav.push(MaterialPageRoute(builder: (_) => const NavigationScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BackHeader(title: 'ROTA · SADECE LİDER'),
              const SizedBox(height: 20),
              Text('NEREYE GİDİYORUZ?', style: MC.display(44, height: 0.95)),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 196,
                  child: Stack(
                    children: [
                      Positioned.fill(child: CustomPaint(painter: MiniRoutePainter())),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: MC.asphalt,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('86 KM · 1 SA 20 DK', style: MC.display(16, spacing: 0.5)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(13, 18, 0, 70),
                      child: DashedLane(dash: 16, gap: 10),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final s in _stops) ...[
                            _StopCard(stop: s),
                            const SizedBox(height: 8),
                          ],
                          SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: _addStop,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: MC.line, width: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text('+ DURAK EKLE', style: MC.display(17)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in _options.entries)
                    FilterChip(
                      label: Text(entry.key),
                      selected: entry.value,
                      showCheckmark: false,
                      onSelected: (v) => setState(() => _options[entry.key] = v),
                      labelStyle: MC.body(
                        14,
                        color: entry.value ? MC.asphalt : MC.white,
                        weight: FontWeight.w600,
                      ),
                      backgroundColor: Colors.transparent,
                      selectedColor: MC.yellow,
                      side: BorderSide(color: entry.value ? MC.yellow : MC.line, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    ),
                ],
              ),
              const Spacer(),
              const SizedBox(height: 20),
              BigButton(
                label: 'ROTAYI KONVOYA GÖNDER',
                fontSize: 24,
                trailing: const Icon(Icons.arrow_forward_rounded, color: MC.asphalt, size: 28),
                onTap: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({required this.stop});

  final _Stop stop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: MC.card, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stop.kind, style: MC.body(12, color: MC.grey)),
                Text(stop.name, style: MC.body(16, weight: FontWeight.w600)),
              ],
            ),
          ),
          if (stop.extra != null) Text(stop.extra!, style: MC.label(14, spacing: 1)),
        ],
      ),
    );
  }
}
