import 'package:flutter/material.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Dacha>? items;
  String _key = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    final key = '${s.favorites.toList()..sort()}${s.datesLabel}';
    if (key != _key) {
      _key = key;
      load();
    }
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    if (s.favorites.isEmpty) {
      setState(() => items = []);
      return;
    }
    try {
      final r = await s.api.dachas({'ids': s.favorites.join(','), 'date_from': isoDay(s.dateFrom), 'date_to': isoDay(s.dateTo)});
      if (mounted) setState(() => items = r);
    } catch (_) {
      if (mounted) setState(() => items = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sevimlilar')),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items!.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text("Yoqqan dachalarni yurakcha bilan belgilang.\nUlar shu yerda saqlanadi.", textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: items!.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => DachaCard(items![i], onTap: () => openDacha(context, items![i].id)),
                ),
    );
  }
}
