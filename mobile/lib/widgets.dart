import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'state.dart';
import 'theme.dart';

IconData amenityIcon(String code) => switch (code) {
      'pool' || 'heated_pool' => Icons.pool_rounded,
      'billiards' => Icons.sports_bar_rounded,
      'tennis' => Icons.sports_tennis_rounded,
      'computer' => Icons.computer_rounded,
      'playstation' => Icons.sports_esports_rounded,
      'karaoke' => Icons.mic_rounded,
      'sauna' || 'hammam' => Icons.hot_tub_rounded,
      'bbq' => Icons.outdoor_grill_rounded,
      'tapchan' => Icons.deck_rounded,
      'wifi' => Icons.wifi_rounded,
      'parking' => Icons.local_parking_rounded,
      'winter_kitchen' => Icons.kitchen_rounded,
      'ac' => Icons.ac_unit_rounded,
      'kids' => Icons.child_care_rounded,
      _ => Icons.check_circle_outline_rounded,
    };

/// Rasm yoki rasm yo'q bo'lsa chiroyli o'rinbosar.
class Photo extends StatelessWidget {
  const Photo(this.url, {super.key, this.radius = 0});
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const ph = DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF8DB7FF), Color(0xFF3F8F6B)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Center(child: Icon(Icons.cottage_rounded, size: 48, color: Colors.white70)),
    );
    final img = url == null
        ? ph
        : CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, placeholder: (_, __) => const ColoredBox(color: C.line), errorWidget: (_, __, ___) => ph);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox.expand(child: img));
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.d, {super.key, this.solid = true});
  final Dacha d;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final free = d.isFree;
    final until = d.busyUntil;
    final text = free ? "Bo'sh" : (until != null ? '${dayMonth(until)}gacha band' : 'Band');
    final bg = solid ? (free ? C.blue : C.busy) : (free ? C.blueSoft : C.busySoft);
    final fg = solid ? Colors.white : (free ? C.blueDark : const Color(0xFFB42318));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: solid ? Colors.white : fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class FavButton extends StatelessWidget {
  const FavButton(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final on = s.favorites.contains(id);
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: on ? "Sevimlilardan olish" : "Sevimlilarga qo'shish",
        onPressed: () => s.toggleFavorite(id),
        icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: on ? C.busy : C.ink),
      ),
    );
  }
}

class DachaCard extends StatelessWidget {
  const DachaCard(this.d, {super.key, required this.onTap});
  final Dacha d;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(children: [
              Photo(d.cover),
              Positioned(left: 12, top: 12, child: StatusBadge(d)),
              Positioned(right: 8, top: 8, child: FavButton(d.id)),
              if (d.isTop)
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFFC94A), borderRadius: BorderRadius.circular(8)),
                    child: const Text('TOP', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                if (d.isVerified) const Icon(Icons.verified_rounded, color: C.blue, size: 18),
              ]),
              const SizedBox(height: 2),
              Text(d.place, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 10),
              Row(children: [
                _fact(Icons.group_rounded, '${d.guests}'),
                _fact(Icons.bed_rounded, '${d.beds}'),
                for (final a in d.amenities.take(3)) Padding(padding: const EdgeInsets.only(right: 8), child: Icon(amenityIcon(a), size: 18, color: C.muted)),
                const Spacer(),
                Text.rich(TextSpan(children: [
                  TextSpan(text: d.priceWeekday == null ? "Narxni so'rang" : somShort(d.priceWeekday), style: const TextStyle(color: C.blue, fontWeight: FontWeight.w900, fontSize: 16)),
                  if (d.priceWeekday != null) const TextSpan(text: ' /kun', style: TextStyle(color: C.muted, fontSize: 12)),
                ])),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _fact(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(children: [Icon(i, size: 18, color: C.muted), const SizedBox(width: 4), Text(t, style: const TextStyle(fontWeight: FontWeight.w700))]),
      );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry(this.message, this.onRetry, {super.key});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: C.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Qayta urinish')),
          ]),
        ),
      );
}

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

/// Sana oralig'ini tanlash (kalendar).
Future<void> pickDates(BuildContext context) async {
  final s = AppScope.read(context);
  final now = DateUtils.dateOnly(DateTime.now());
  final r = await showDateRangePicker(
    context: context,
    firstDate: now,
    lastDate: now.add(const Duration(days: 365)),
    initialDateRange: DateTimeRange(start: s.dateFrom.isBefore(now) ? now : s.dateFrom, end: s.dateTo.isBefore(now) ? now : s.dateTo),
    helpText: 'Qaysi kunlarga?',
    saveText: 'Tanlash',
  );
  if (r != null) s.setDates(r.start, r.end);
}
