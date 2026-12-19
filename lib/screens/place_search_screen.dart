import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/convoy.dart';
import '../core/routing.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/convoy_map.dart';

/// Yer arama: yazdıkça sonuç gelir; "Konumum" ya da "Haritadan seç" de var.
/// Seçilen yer geri döndürülür.
class PlaceSearchScreen extends StatefulWidget {
  const PlaceSearchScreen({super.key, required this.title, this.initial});

  final String title;
  final Place? initial;

  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends State<PlaceSearchScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  List<Place> _results = [];
  bool _loading = false;
  String? _error;
  int _query = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _search(v));
  }

  Future<void> _search(String v) async {
    final id = ++_query;
    if (v.trim().length < 2) {
      setState(() {
        _results = [];
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await searchPlaces(v, near: Convoy.i.myPos ?? widget.initial?.point);
      if (id != _query || !mounted) return;
      setState(() {
        _results = r;
        _error = r.isEmpty ? 'Sonuç yok. Farklı yazmayı ya da haritadan seçmeyi dene.' : null;
      });
    } catch (e) {
      if (id != _query || !mounted) return;
      setState(() => _error = 'Arama yapılamadı. İnternetini kontrol et.');
    } finally {
      if (id == _query && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _useMyLocation() async {
    setState(() => _loading = true);
    final p = await Convoy.i.currentPosition();
    if (!mounted) return;
    setState(() => _loading = false);
    if (p == null) {
      showInfo(context, 'Konum alınamadı. Konum iznini ve GPS\'i kontrol et.');
      return;
    }
    Navigator.of(context).pop(Place(name: 'Konumum', detail: 'Bulunduğun yer', point: p));
  }

  Future<void> _pickOnMap() async {
    final start = widget.initial?.point ?? Convoy.i.myPos ?? await Convoy.i.currentPosition();
    if (!mounted) return;
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => MapPickScreen(start: start ?? const LatLng(39.0, 35.0))),
    );
    if (place != null && mounted) Navigator.of(context).pop(place);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BackHeader(title: widget.title),
              const SizedBox(height: 16),
              TextField(
                controller: _text,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: MC.body(18, weight: FontWeight.w600),
                onChanged: _onChanged,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: 'Adres, yer, şehir…',
                  prefixIcon: const Icon(Icons.search_rounded, color: MC.grey),
                  suffixIcon: _loading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: MC.yellow)),
                        )
                      : null,
                  filled: true,
                  fillColor: MC.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickButton(
                      icon: Icons.my_location_rounded,
                      text: 'Konumum',
                      onTap: _useMyLocation,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickButton(
                      icon: Icons.touch_app_rounded,
                      text: 'Haritadan seç',
                      onTap: _pickOnMap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_error!, style: MC.body(14, color: MC.grey)),
                ),
              Expanded(
                child: ListView.separated(
                  itemCount: _results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: MC.card),
                  itemBuilder: (_, i) {
                    final p = _results[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      leading: const Icon(Icons.place_rounded, color: MC.yellow),
                      title: Text(p.name, style: MC.body(16, weight: FontWeight.w600)),
                      subtitle: p.detail.isEmpty
                          ? null
                          : Text(p.detail, style: MC.body(13, color: MC.grey)),
                      onTap: () => Navigator.of(context).pop(p),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MC.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: MC.yellow, size: 20),
              const SizedBox(width: 8),
              Text(text, style: MC.body(15, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Haritayı kaydırıp ortadaki işareti istenen yere getir, "Bu noktayı seç".
class MapPickScreen extends StatefulWidget {
  const MapPickScreen({super.key, required this.start});

  final LatLng start;

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  final _map = MapController();
  late LatLng _center = widget.start;
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    final place = await placeAt(_center);
    if (mounted) Navigator.of(context).pop(place);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.start,
              initialZoom: 15,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onPositionChanged: (camera, hasGesture) => _center = camera.center,
            ),
            children: [darkTiles()],
          ),
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.location_on_rounded, color: MC.yellow, size: 48),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  RoundIcon(
                    icon: Icons.arrow_back_rounded,
                    label: 'Geri',
                    bg: MC.asphalt,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                          color: MC.asphalt, borderRadius: BorderRadius.circular(14)),
                      child: Text('Haritayı kaydır, sarı işareti yere getir',
                          style: MC.body(14)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(left: 0, bottom: 0, child: MapCredit()),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: BigButton(
                label: _busy ? 'BEKLE…' : 'BU NOKTAYI SEÇ',
                center: true,
                onTap: _busy ? null : _pick,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
