import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/convoy.dart';
import '../core/routing.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/convoy_map.dart';
import 'navigation_screen.dart';
import 'place_search_screen.dart';

/// Rota: lider durakları seçer, düzeltir, sıralar ve konvoya gönderir.
/// Diğerleri rotayı burada görür.
class RoutePlanScreen extends StatefulWidget {
  const RoutePlanScreen({super.key});

  @override
  State<RoutePlanScreen> createState() => _RoutePlanScreenState();
}

class _RoutePlanScreenState extends State<RoutePlanScreen> {
  final _map = MapController();
  bool _mapReady = false;
  late List<Place> _stops;
  late RouteOptions _options;
  RouteResult? _preview;
  bool _routing = false;
  String? _error;
  Timer? _debounce;
  bool _sending = false;

  bool get _leader => Convoy.i.amLeader;

  @override
  void initState() {
    super.initState();
    final c = Convoy.i;
    _stops = List.of(c.stops);
    _options = c.options;
    _preview = c.route;
    if (_stops.isEmpty && _leader) _addMyLocationAsStart();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _addMyLocationAsStart() async {
    final p = await Convoy.i.currentPosition();
    if (p == null || !mounted || _stops.isNotEmpty) return;
    setState(() => _stops.insert(0, Place(name: 'Konumum', detail: 'Çıkış noktası', point: p)));
    _fit();
  }

  void _changed() {
    setState(() {
      _error = null;
      if (_stops.length < 2) _preview = null;
    });
    _debounce?.cancel();
    if (_stops.length >= 2) {
      _debounce = Timer(const Duration(milliseconds: 600), _computePreview);
    }
    _fit();
  }

  Future<void> _computePreview() async {
    final snapshot = List.of(_stops);
    setState(() => _routing = true);
    try {
      final r = await fetchRoute([for (final s in snapshot) s.point], options: _options);
      if (!mounted) return;
      setState(() {
        _preview = r;
        _error = null;
      });
      _fit();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Rota hesaplanamadı. Durakları kontrol et ya da tekrar dene.');
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  void _fit() {
    if (!_mapReady) return;
    final pts = <LatLng>[
      ...?_preview?.points,
      for (final s in _stops) s.point,
    ];
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      _map.move(pts.first, 14);
      return;
    }
    _map.fitCamera(CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(pts),
      padding: const EdgeInsets.all(36),
      maxZoom: 16,
    ));
  }

  Future<void> _editStop(int index) async {
    final current = index < _stops.length ? _stops[index] : null;
    final place = await Navigator.of(context).push<Place>(MaterialPageRoute(
      builder: (_) => PlaceSearchScreen(
        title: current == null ? 'DURAK EKLE' : 'DURAĞI DEĞİŞTİR',
        initial: current,
      ),
    ));
    if (place == null || !mounted) return;
    setState(() {
      if (current == null) {
        _stops.add(place);
      } else {
        _stops[index] = place;
      }
    });
    _changed();
  }

  void _remove(int index) {
    setState(() => _stops.removeAt(index));
    _changed();
  }

  Future<void> _onLongPress(LatLng p) async {
    if (!_leader) return;
    final place = await placeAt(p);
    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: MC.card,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(place.name, style: MC.body(17, weight: FontWeight.w600)),
              subtitle: Text(place.detail, style: MC.body(13, color: MC.grey)),
            ),
            ListTile(
              leading: const Icon(Icons.flag_rounded, color: MC.yellow),
              title: Text('Varış noktası yap', style: MC.body(16)),
              onTap: () => Navigator.of(context).pop('end'),
            ),
            ListTile(
              leading: const Icon(Icons.add_location_alt_rounded, color: MC.yellow),
              title: Text('Varıştan önce durak olarak ekle', style: MC.body(16)),
              onTap: () => Navigator.of(context).pop('stop'),
            ),
            if (_stops.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.trip_origin_rounded, color: MC.yellow),
                title: Text('Çıkış noktası yap', style: MC.body(16)),
                onTap: () => Navigator.of(context).pop('start'),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      if (choice == 'end' || _stops.length < 2) {
        _stops.add(place);
      } else if (choice == 'stop') {
        _stops.insert(_stops.length - 1, place);
      } else {
        _stops[0] = place;
      }
    });
    _changed();
  }

  Future<void> _send() async {
    if (_stops.length < 2) {
      showInfo(context, 'En az bir çıkış ve bir varış noktası gerekli.');
      return;
    }
    setState(() => _sending = true);
    await Convoy.i.shareRoute(_stops, _options);
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const NavigationScreen()));
  }

  void _toggle(String which) {
    setState(() {
      _options = RouteOptions(
        avoidMotorway: which == 'mw' ? !_options.avoidMotorway : _options.avoidMotorway,
        avoidToll: which == 'tl' ? !_options.avoidToll : _options.avoidToll,
        avoidFerry: which == 'fr' ? !_options.avoidFerry : _options.avoidFerry,
      );
    });
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final r = _preview;
    final me = Convoy.i.myPos;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: BackHeader(title: _leader ? 'ROTA · DURAKLARI DÜZENLE' : 'ROTA · LİDER BELİRLER'),
            ),
            SizedBox(
              height: 240,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: me ?? (_stops.isNotEmpty ? _stops.first.point : const LatLng(39.0, 35.0)),
                      initialZoom: me != null || _stops.isNotEmpty ? 12 : 5,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onMapReady: () {
                        _mapReady = true;
                        _fit();
                      },
                      onLongPress: (_, p) => _onLongPress(p),
                    ),
                    children: [
                      mapTiles(),
                      if (r != null) PolylineLayer(polylines: routeLines(r)),
                      MarkerLayer(markers: [
                        if (me != null) myMarker(me, Convoy.i.myHeading),
                        ...stopMarkers(_stops),
                      ]),
                    ],
                  ),
                  const Positioned(right: 0, bottom: 0, child: MapCredit()),
                  if (r != null || _routing)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: MC.asphalt, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          _routing
                              ? 'HESAPLANIYOR…'
                              : '${shortDistance(r!.distance).toUpperCase()} · ${_duration(r.duration)}',
                          style: MC.display(16, spacing: 0.5),
                        ),
                      ),
                    ),
                  if (_leader)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: const Color(0xCC17181A), borderRadius: BorderRadius.circular(8)),
                        child: Text('Nokta eklemek için haritaya basılı tut',
                            style: MC.body(12, color: MC.white)),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _leader ? _editableList() : _readOnlyList(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: _leader
                  ? BigButton(
                      label: _sending ? 'GÖNDERİLİYOR…' : 'ROTAYI KONVOYA GÖNDER',
                      fontSize: 24,
                      trailing: const Icon(Icons.send_rounded, color: MC.asphalt, size: 26),
                      onTap: _sending ? null : _send,
                    )
                  : BigButton(
                      label: 'NAVİGASYONU AÇ',
                      fontSize: 24,
                      trailing: const Icon(Icons.navigation_rounded, color: MC.asphalt),
                      onTap: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const NavigationScreen())),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editableList() {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      buildDefaultDragHandles: false,
      itemCount: _stops.length,
      onReorder: (from, to) {
        setState(() {
          if (to > from) to -= 1;
          final s = _stops.removeAt(from);
          _stops.insert(to, s);
        });
        _changed();
      },
      itemBuilder: (context, i) => Padding(
        key: ValueKey('${_stops[i].point.latitude},${_stops[i].point.longitude},$i'),
        padding: const EdgeInsets.only(bottom: 8),
        child: _StopTile(
          index: i,
          count: _stops.length,
          place: _stops[i],
          onEdit: () => _editStop(i),
          onRemove: () => _remove(i),
          dragHandle: ReorderableDragStartListener(
            index: i,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.drag_indicator_rounded, color: MC.grey),
            ),
          ),
        ),
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => _editStop(_stops.length),
              icon: const Icon(Icons.add_rounded, color: MC.white),
              label: Text(_stops.isEmpty ? 'ÇIKIŞ NOKTASI EKLE' : (_stops.length == 1 ? 'VARIŞ NOKTASI EKLE' : 'DURAK EKLE'),
                  style: MC.display(17)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: MC.line, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _OptionChip(text: 'Ücretli otoyolsuz', on: _options.avoidToll, onTap: () => _toggle('tl')),
              _OptionChip(text: 'Sakin yollar · uzun', on: _options.avoidMotorway, onTap: () => _toggle('mw')),
              _OptionChip(text: 'Feribotsuz', on: _options.avoidFerry, onTap: () => _toggle('fr')),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            WarningBox(text: _error!, action: 'TEKRAR', onAction: _computePreview),
          ],
          if (_preview != null && _preview!.excluded != _options.exclude) ...[
            const SizedBox(height: 12),
            WarningBox(
              text: 'Seçeneklerin hepsi birlikte uygulanamadı. '
                  'Uygulanan: ${_excludeText(_preview!.excluded)}.',
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Yanlış bir durağa dokunup değiştirebilir, çarpıyla silebilir, '
            'sağdaki tutamaktan sürükleyip sırasını değiştirebilirsin.',
            style: MC.body(12, color: MC.grey),
          ),
        ],
      ),
    );
  }

  Widget _readOnlyList() {
    if (_stops.length < 2) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Lider henüz rota belirlemedi. Belirleyince burada ve haritada görünecek.',
            style: MC.body(15, color: MC.grey)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      itemCount: _stops.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _StopTile(index: i, count: _stops.length, place: _stops[i]),
      ),
    );
  }

  static String _excludeText(String ex) {
    if (ex.isEmpty) return 'hiçbiri';
    const names = {'motorway': 'sakin yollar', 'toll': 'ücretli otoyolsuz', 'ferry': 'feribotsuz'};
    return ex.split(',').map((e) => names[e] ?? e).join(', ');
  }

  static String _duration(double seconds) {
    final m = (seconds / 60).round();
    if (m < 60) return '$m DK';
    return '${m ~/ 60} SA ${m % 60} DK';
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.index,
    required this.count,
    required this.place,
    this.onEdit,
    this.onRemove,
    this.dragHandle,
  });

  final int index;
  final int count;
  final Place place;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    final kind = index == 0 ? 'Çıkış' : (index == count - 1 ? 'Varış' : 'Durak $index');
    return Material(
      color: MC.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index == count - 1 ? MC.yellow : MC.asphalt,
                  shape: BoxShape.circle,
                  border: Border.all(color: MC.yellow, width: 2),
                ),
                child: Text('${index + 1}',
                    style: MC.display(14,
                        color: index == count - 1 ? MC.asphalt : MC.yellow, spacing: 0)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kind, style: MC.body(12, color: MC.grey)),
                    Text(place.name,
                        overflow: TextOverflow.ellipsis,
                        style: MC.body(16, weight: FontWeight.w600)),
                    if (place.detail.isNotEmpty)
                      Text(place.detail,
                          overflow: TextOverflow.ellipsis,
                          style: MC.body(12, color: MC.grey)),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Sil',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, color: MC.grey),
                ),
              if (dragHandle != null) dragHandle!,
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({required this.text, required this.on, required this.onTap});

  final String text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: on ? MC.yellow : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: on ? MC.yellow : MC.line, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(text,
              style: MC.body(14, weight: FontWeight.w600, color: on ? MC.asphalt : MC.white)),
        ),
      ),
    );
  }
}
