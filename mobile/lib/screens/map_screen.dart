import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail.dart';
import 'filters.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final map = MapController();
  List<Dacha> items = [];
  Dacha? selected;
  String? error;
  String? _lastQuery;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = AppScope.of(context).query(withRegion: false).toString();
    if (q != _lastQuery) {
      _lastQuery = q;
      load();
    }
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    try {
      final r = await s.api.dachas(s.query(withRegion: false));
      if (!mounted) return;
      final first = items.isEmpty && r.isNotEmpty;
      setState(() {
        items = r;
        error = null;
        if (selected != null) selected = r.where((d) => d.id == selected!.id).firstOrNull;
      });
      if (first) _fit();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  void _fit() {
    if (items.length < 2) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        map.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([for (final d in items) LatLng(d.lat, d.lng)]),
          padding: const EdgeInsets.fromLTRB(60, 180, 60, 200),
        ));
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final free = items.where((d) => d.isFree).length;
    return Stack(children: [
      FlutterMap(
        mapController: map,
        options: MapOptions(
          initialCenter: const LatLng(41.55, 69.85),
          initialZoom: 9.5,
          onTap: (_, __) => setState(() => selected = null),
        ),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'uz.dachabor.app'),
          MarkerLayer(markers: [
            for (final d in items)
              Marker(
                point: LatLng(d.lat, d.lng),
                width: 96,
                height: 40,
                child: _Pin(d, selected: selected?.id == d.id, onTap: () => setState(() => selected = d)),
              ),
          ]),
          const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap')]),
        ],
      ),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Material(
                  color: Colors.white,
                  elevation: 3,
                  shadowColor: Colors.black26,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => pickDates(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(children: [
                        const Icon(Icons.calendar_month_rounded, color: C.blue, size: 20),
                        const SizedBox(width: 8),
                        Text(s.datesLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Badge(
                isLabelVisible: s.activeFilters > 0,
                label: Text('${s.activeFilters}'),
                child: IconButton.filled(
                  style: IconButton.styleFrom(minimumSize: const Size(50, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () => showFilters(context),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _legend(C.blue, "Bo'sh · $free"),
              const SizedBox(width: 8),
              _legend(C.busy, 'Band · ${items.length - free}'),
            ]),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: _legend(C.muted, error!)),
          ]),
        ),
      ),
      if (selected != null)
        Positioned(left: 16, right: 16, bottom: 16, child: _SelectedCard(selected!)),
    ]);
  }

  Widget _legend(Color c, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      );
}

class _Pin extends StatelessWidget {
  const _Pin(this.d, {required this.selected, required this.onTap});
  final Dacha d;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = d.isFree ? C.blue : C.busy;
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? C.ink : color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Text(d.priceWeekday == null ? (d.isFree ? "Bo'sh" : 'Band') : somShort(d.priceWeekday),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
        ),
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard(this.d);
  final Dacha d;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 8,
        shadowColor: Colors.black38,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => openDacha(context, d.id),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              SizedBox(width: 104, height: 104, child: Photo(d.cover, radius: 16)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StatusBadge(d, solid: false),
                  const SizedBox(height: 6),
                  Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text('${d.place} · ${d.guests} mehmon', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(som(d.priceWeekday), style: const TextStyle(color: C.blue, fontWeight: FontWeight.w900)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        ),
      );
}
