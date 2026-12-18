import 'package:flutter/material.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail.dart';
import 'filters.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenMap});
  final VoidCallback onOpenMap;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Dacha>? items;
  String? error;
  String q = '';
  Map<String, String>? _lastQuery;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final query = {...AppScope.of(context).query(), if (q.isNotEmpty) 'q': q};
    if (_lastQuery == null || query.toString() != _lastQuery.toString()) {
      _lastQuery = query;
      load();
    }
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() => error = null);
    try {
      final r = await s.api.dachas({...s.query(), if (q.isNotEmpty) 'q': q});
      r.sort((a, b) => (b.isFree ? 1 : 0) - (a.isFree ? 1 : 0));
      if (mounted) setState(() => items = r);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cfg = s.config;
    final free = items?.where((d) => d.isFree).length ?? 0;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await s.loadConfig();
          await load();
        },
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList.list(children: [
              if (cfg?.homeBackground != null)
                _Hero(image: cfg!.homeBackground!, title: cfg.homeTitle, onOpenMap: widget.onOpenMap)
              else
                Row(children: [
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hudud', style: TextStyle(color: C.muted, fontSize: 13)),
                      Text('Toshkent viloyati', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  IconButton.filledTonal(tooltip: 'Xarita', onPressed: widget.onOpenMap, icon: const Icon(Icons.map_rounded)),
                ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Dacha yoki joy nomi'),
                    onSubmitted: (v) {
                      q = v.trim();
                      didChangeDependencies();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Badge(
                  isLabelVisible: s.activeFilters > 0,
                  label: Text('${s.activeFilters}'),
                  child: IconButton.filled(
                    style: IconButton.styleFrom(minimumSize: const Size(52, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    tooltip: 'Filtrlar',
                    onPressed: () => showFilters(context),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              _DatePill(onTap: () => pickDates(context)),
              const SizedBox(height: 14),
              if (cfg != null)
                SizedBox(
                  height: 40,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    _chip('Hammasi', s.regionId == null, () => s.setFilters(clearRegion: true)),
                    for (final r in cfg.regions.where((r) => r.count > 0))
                      _chip(r.name.replaceAll(' tumani', ''), s.regionId == r.id, () => s.setFilters(regionId: r.id)),
                  ]),
                ),
              for (final b in cfg?.banners ?? const <Map<String, dynamic>>[]) _Banner(b),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: Text(items == null ? 'Dachalar' : "$free ta dacha bo'sh",
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                ),
                Text(s.datesLabel, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 12),
            ]),
          ),
          if (error != null)
            SliverFillRemaining(hasScrollBody: false, child: ErrorRetry(error!, load))
          else if (items == null)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
          else if (items!.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text("Bu shartlarga mos dacha topilmadi.\nFiltrlarni o'zgartirib ko'ring.", textAlign: TextAlign.center, style: TextStyle(color: C.muted))),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.separated(
                itemCount: items!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (_, i) => DachaCard(items![i], onTap: () => openDacha(context, items![i].id)),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          selectedColor: C.blue,
          backgroundColor: Colors.white,
          labelStyle: TextStyle(color: on ? Colors.white : C.ink, fontWeight: FontWeight.w700),
          onSelected: (_) => tap(),
        ),
      );
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            const Icon(Icons.calendar_month_rounded, color: C.blue, size: 20),
            const SizedBox(width: 10),
            Text(s.datesLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
            if (s.guests > 0) Text('  ·  ${s.guests} mehmon', style: const TextStyle(color: C.muted)),
            const Spacer(),
            const Text("O'zgartirish", style: TextStyle(color: C.blue, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.b);
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    Color color = C.blue;
    final hex = (b['color'] as String?)?.replaceAll('#', '');
    if (hex != null && hex.length == 6) color = Color(int.parse('FF$hex', radix: 16));
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${b['title'] ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
        if (b['subtitle'] != null) Text('${b['subtitle']}', style: const TextStyle(color: Colors.white70)),
      ]),
    );
  }
}

/// Admin paneldan yuklangan fon rasmi bilan bosh sahifa tepasi.
class _Hero extends StatelessWidget {
  const _Hero({required this.image, required this.title, required this.onOpenMap});
  final String image, title;
  final VoidCallback onOpenMap;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 190,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(fit: StackFit.expand, children: [
            Photo(image),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black12, Colors.black54]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.place_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  const Text('Toshkent viloyati', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: C.ink),
                    tooltip: 'Xarita',
                    onPressed: onOpenMap,
                    icon: const Icon(Icons.map_rounded),
                  ),
                ]),
                const Spacer(),
                Text(title, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 24, height: 1.15, fontWeight: FontWeight.w900)),
              ]),
            ),
          ]),
        ),
      );
}
