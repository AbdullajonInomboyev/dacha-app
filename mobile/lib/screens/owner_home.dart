import 'package:flutter/material.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'owner_calendar.dart';
import 'owner_edit.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});
  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  List<Dacha>? items;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await AppScope.read(context).api.myDachas();
      if (mounted) setState(() => (items = r, error = null));
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mening dachalarim'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'renter') s.setRole('renter');
              if (v == 'logout') s.logout();
              if (v == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Hisobni o'chirish"),
                    content: const Text("Hisobingiz va barcha dachalaringiz butunlay o'chiriladi. Buni qaytarib bo'lmaydi."),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Bekor qilish')),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("O'chirish", style: TextStyle(color: C.busy))),
                    ],
                  ),
                );
                if (ok == true) {
                  await s.api.deleteAccount();
                  s.logout();
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'renter', child: Text("Ijarachi sifatida ko'rish")),
              PopupMenuItem(value: 'logout', child: Text('Chiqish')),
              PopupMenuItem(value: 'delete', child: Text("Hisobni o'chirish")),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _go(const OwnerEditScreen()),
        icon: const Icon(Icons.add_home_rounded),
        label: const Text("Dacha qo'shish"),
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: error != null
            ? ListView(children: [SizedBox(height: 400, child: ErrorRetry(error!, load))])
            : items == null
                ? const Center(child: CircularProgressIndicator())
                : items!.isEmpty
                    ? ListView(padding: const EdgeInsets.all(32), children: const [
                        SizedBox(height: 80),
                        Icon(Icons.cottage_outlined, size: 64, color: C.muted),
                        SizedBox(height: 12),
                        Text("Hali dacha qo'shmagansiz.\nPastdagi tugmani bosing.", textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 16)),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                        itemCount: items!.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (_, i) => _OwnerCard(
                          items![i],
                          onCalendar: () => _go(OwnerCalendarScreen(dacha: items![i])),
                          onEdit: () => _go(OwnerEditScreen(dacha: items![i])),
                          onTouch: () async {
                            await s.api.touch(items![i].id);
                            if (context.mounted) toast(context, "Rahmat! Bandlik tasdiqlandi.");
                            load();
                          },
                        ),
                      ),
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard(this.d, {required this.onCalendar, required this.onEdit, required this.onTouch});
  final Dacha d;
  final VoidCallback onCalendar, onEdit, onTouch;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (d.status) {
      'approved' => ('Ilovada ko\'rinmoqda', const Color(0xFF12805C)),
      'rejected' => ('Rad etildi, tahrirlang', C.busy),
      'hidden' => ('Yashirilgan', C.muted),
      _ => ('Tekshiruvda', const Color(0xFFB54708)),
    };
    final today = DateUtils.dateOnly(DateTime.now());
    final busyNow = d.busy.where((r) => r.contains(today)).isNotEmpty;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 140,
          child: Stack(children: [
            Photo(d.photos.isEmpty ? null : d.photos.first),
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text(d.place.isEmpty ? 'Hudud aniqlanmoqda' : d.place, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.circle, size: 10, color: busyNow ? C.busy : C.blue),
              const SizedBox(width: 6),
              Text(busyNow ? 'Bugun band' : "Bugun bo'sh", style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text("${d.j['views'] ?? 0} ko'rish · ${d.j['calls'] ?? 0} qo'ng'iroq", style: const TextStyle(color: C.muted, fontSize: 13)),
            ]),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: onCalendar, icon: const Icon(Icons.event_busy_rounded), label: const Text('Band kunlarni belgilash')),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: onEdit, child: const Text('Tahrirlash'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: onTouch, child: const Text("Bandlik to'g'ri"))),
            ]),
          ]),
        ),
      ]),
    );
  }
}
