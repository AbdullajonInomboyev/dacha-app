import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../route_sheet.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'month_grid.dart';

void openDacha(BuildContext context, int id) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(id: id)));

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.id});
  final int id;
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Dacha? d;
  String? error;
  int photo = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    try {
      final r = await s.api.dacha(widget.id, {'date_from': isoDay(s.dateFrom), 'date_to': isoDay(s.dateTo)});
      if (mounted) setState(() => d = r);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> _open(Uri u) async {
    if (!await launchUrl(u, mode: LaunchMode.externalApplication) && mounted) toast(context, "Ochib bo'lmadi");
  }

  @override
  Widget build(BuildContext context) {
    if (this.d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: error != null ? ErrorRetry(error!, load) : const Center(child: CircularProgressIndicator()),
      );
    }
    final d = this.d!;
    final s = AppScope.of(context);
    final cfg = s.config;
    final photos = d.photos.isEmpty ? <String?>[null] : d.photos;
    final updated = d.updatedAt;
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          backgroundColor: Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(6),
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: C.ink),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          actions: [Padding(padding: const EdgeInsets.only(right: 8), child: FavButton(d.id))],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(children: [
              PageView.builder(
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => photo = i),
                itemBuilder: (_, i) => Photo(photos[i]),
              ),
              if (photos.length > 1)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                    child: Text('${photo + 1} / ${photos.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          sliver: SliverList.list(children: [
            Row(children: [StatusBadge(d, solid: false), const Spacer(), Text(s.datesLabel, style: const TextStyle(color: C.muted))]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(d.title, style: const TextStyle(fontSize: 26, height: 1.15, fontWeight: FontWeight.w900))),
              if (d.isVerified) const Tooltip(message: 'Tasdiqlangan', child: Icon(Icons.verified_rounded, color: C.blue)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.place_outlined, size: 18, color: C.muted),
              const SizedBox(width: 4),
              Expanded(child: Text(d.place, style: const TextStyle(color: C.muted))),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _fact('${d.guests}', 'mehmon'),
              _fact('${d.rooms}', 'xona'),
              _fact('${d.beds}', 'yotoq'),
              _fact('${d.bathrooms}', 'hammom'),
            ]),
            if (d.amenities.isNotEmpty) ...[
              _h('Qulayliklar'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in d.amenities)
                  Chip(avatar: Icon(amenityIcon(a), size: 18, color: C.blue), label: Text(cfg?.amenity(a)?.name ?? a), backgroundColor: Colors.white),
              ]),
            ],
            _h('Bandlik'),
            if (updated != null)
              Text(
                'Yangilangan: ${_ago(updated)}${d.isStale ? '. Egasidan aniqlashtiring.' : ''}',
                style: TextStyle(color: d.isStale ? const Color(0xFFB54708) : C.muted, fontSize: 13),
              ),
            const SizedBox(height: 10),
            MonthGrid(month: DateTime.now(), busy: d.busy, selectedFrom: s.dateFrom, selectedTo: s.dateTo),
            const SizedBox(height: 12),
            MonthGrid(month: DateTime(DateTime.now().year, DateTime.now().month + 1), busy: d.busy, selectedFrom: s.dateFrom, selectedTo: s.dateTo),
            _h('Qoidalar'),
            _rule(Icons.login_rounded, 'Kirish ${_t(d.j['check_in'])} dan, chiqish ${_t(d.j['check_out'])} gacha'),
            if (d.j['family_only'] == true) _rule(Icons.family_restroom_rounded, 'Faqat oilalar uchun'),
            _rule(Icons.no_drinks_rounded, d.j['alcohol_allowed'] == true ? 'Spirtli ichimlik mumkin' : 'Spirtli ichimlik mumkin emas'),
            _rule(Icons.pets_rounded, d.j['pets_allowed'] == true ? 'Uy hayvonlari bilan mumkin' : 'Uy hayvonlari mumkin emas'),
            if (d.description.isNotEmpty) ...[_h('Tavsif'), Text(d.description, style: const TextStyle(height: 1.5))],
            const SizedBox(height: 16),
            TextButton.icon(onPressed: () => _report(context, d), icon: const Icon(Icons.flag_outlined), label: const Text("Shikoyat qilish")),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.line))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(som(d.priceWeekday), style: const TextStyle(color: C.blue, fontSize: 20, fontWeight: FontWeight.w900)),
              const Spacer(),
              if (d.priceWeekday != null)
                Text(d.priceWeekend != null && d.priceWeekend != d.priceWeekday ? 'kuniga · dam olish ${somShort(d.priceWeekend)}' : 'kuniga',
                    style: const TextStyle(color: C.muted, fontSize: 13)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () {
                    s.api.logCall(d.id);
                    _open(Uri(scheme: 'tel', path: d.phone));
                  },
                  icon: const Icon(Icons.call_rounded),
                  label: const Text("Qo'ng'iroq"),
                ),
              ),
              if (d.telegram.isNotEmpty) ...[
                const SizedBox(width: 8),
                _square(Icons.send_rounded, 'Telegramda yozish', () => _open(Uri.parse('https://t.me/${d.telegram.replaceAll('@', '')}'))),
              ],
              const SizedBox(width: 8),
              _square(Icons.navigation_rounded, "Yo'lga chiqish",
                  () => showRouteSheet(context, lat: d.lat, lng: d.lng, title: d.title)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _square(IconData i, String tip, VoidCallback f) => SizedBox(
        width: 56,
        height: 54,
        child: IconButton.filledTonal(
          tooltip: tip,
          style: IconButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: f,
          icon: Icon(i),
        ),
      );

  Widget _fact(String n, String t) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(n, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            Text(t, style: const TextStyle(color: C.muted, fontSize: 12)),
          ]),
        ),
      );

  Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 24, bottom: 10), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)));

  Widget _rule(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [Icon(i, size: 20, color: C.muted), const SizedBox(width: 10), Expanded(child: Text(t))]),
      );

  String _t(dynamic v) => v is String && v.length >= 5 ? v.substring(0, 5) : '';

  String _ago(DateTime t) {
    final m = DateTime.now().difference(t).inMinutes;
    if (m < 60) return '${m < 1 ? 1 : m} daqiqa oldin';
    if (m < 60 * 24) return '${m ~/ 60} soat oldin';
    return '${m ~/ (60 * 24)} kun oldin';
  }

  Future<void> _report(BuildContext context, Dacha d) async {
    final reasons = ["Soxta e'lon", "Narx noto'g'ri", "Bandlik noto'g'ri", 'Telefon ishlamaydi', 'Boshqa'];
    final s = AppScope.read(context);
    final r = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final x in reasons) ListTile(title: Text(x), onTap: () => Navigator.pop(context, x)),
        ]),
      ),
    );
    if (r == null) return;
    try {
      await s.api.report(d.id, r, '');
      if (context.mounted) toast(context, 'Rahmat! Shikoyatingiz ko\'rib chiqiladi.');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }
}
