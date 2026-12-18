import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets.dart';

Future<void> showFilters(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => const _FiltersSheet(),
    );

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet();
  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late int guests;
  int? price;
  late Set<String> am;
  late bool onlyFree;
  static const prices = [1000000, 2000000, 3000000, 5000000, 8000000];

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    guests = s.guests;
    price = s.priceMax;
    am = {...s.amenities};
    onlyFree = s.onlyFree;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cfg = s.config;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Column(children: [
        Expanded(
          child: ListView(controller: ctrl, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
            const Text('Filtrlar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("Faqat bo'sh dachalar", style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.datesLabel),
              value: onlyFree,
              onChanged: (v) => setState(() => onlyFree = v),
            ),
            const Divider(),
            Row(children: [
              const Expanded(child: Text('Mehmonlar soni', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              IconButton.outlined(onPressed: guests > 0 ? () => setState(() => guests -= 1) : null, icon: const Icon(Icons.remove)),
              SizedBox(width: 44, child: Text(guests == 0 ? 'Farqi yo\'q' : '$guests', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
              IconButton.outlined(onPressed: () => setState(() => guests += 1), icon: const Icon(Icons.add)),
            ]),
            const Divider(),
            const SizedBox(height: 8),
            const Text('Narxi kuniga, gacha', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('Farqi yo\'q'), selected: price == null, onSelected: (_) => setState(() => price = null)),
              for (final p in prices) ChoiceChip(label: Text('${p ~/ 1000000} mln'), selected: price == p, onSelected: (_) => setState(() => price = p)),
            ]),
            const SizedBox(height: 18),
            const Text('Qulayliklar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in cfg?.amenities ?? const [])
                FilterChip(
                  avatar: Icon(amenityIcon(a.code), size: 18),
                  label: Text(a.name),
                  selected: am.contains(a.code),
                  onSelected: (v) => setState(() => v ? am.add(a.code) : am.remove(a.code)),
                ),
            ]),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    guests = 0;
                    price = null;
                    am = {};
                    onlyFree = false;
                  }),
                  child: const Text('Tozalash'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () {
                    s.setFilters(guests: guests, priceMax: price, clearPrice: price == null, amenities: am, onlyFree: onlyFree);
                    Navigator.pop(context);
                  },
                  child: const Text("Ko'rsatish"),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

