import 'package:flutter/material.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'month_grid.dart';

/// Egasi kunlarni bosib band/bo'sh qiladi. Saqlanganda ketma-ket kunlar oraliqlarga yig'iladi.
class OwnerCalendarScreen extends StatefulWidget {
  const OwnerCalendarScreen({super.key, required this.dacha});
  final Dacha dacha;
  @override
  State<OwnerCalendarScreen> createState() => _OwnerCalendarScreenState();
}

class _OwnerCalendarScreenState extends State<OwnerCalendarScreen> {
  late Set<DateTime> days;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    days = {};
    for (final r in widget.dacha.busy) {
      for (var d = r.start; !d.isAfter(r.end); d = d.add(const Duration(days: 1))) {
        days.add(DateUtils.dateOnly(d));
      }
    }
  }

  List<BusyRange> get ranges {
    final sorted = days.toList()..sort();
    final out = <BusyRange>[];
    for (final d in sorted) {
      if (out.isNotEmpty && DateUtils.isSameDay(out.last.end.add(const Duration(days: 1)), d)) {
        out[out.length - 1] = BusyRange(out.last.start, d);
      } else {
        out.add(BusyRange(d, d));
      }
    }
    return out;
  }

  String get summary {
    final today = DateUtils.dateOnly(DateTime.now());
    if (!days.contains(today)) return "Xaritada hozir: bo'sh (ko'k belgi)";
    var end = today;
    while (days.contains(end.add(const Duration(days: 1)))) {
      end = end.add(const Duration(days: 1));
    }
    return 'Xaritada hozir: ${dayMonth(end)}gacha band (qizil belgi)';
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await AppScope.read(context).api.setBusy(widget.dacha.id, ranges);
      if (mounted) {
        toast(context, 'Saqlandi');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(widget.dacha.title)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
        const Text('Band kunlarni bosing. Qayta bossangiz, kun yana bo\'sh bo\'ladi.', style: TextStyle(color: C.muted)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: days.contains(DateUtils.dateOnly(now)) ? C.busySoft : C.blueSoft, borderRadius: BorderRadius.circular(16)),
          child: Text(summary, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 16),
        for (var m = 0; m < 4; m++) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: MonthGrid(
              month: DateTime(now.year, now.month + m),
              busy: ranges,
              onTap: (d) => setState(() => days.contains(d) ? days.remove(d) : days.add(d)),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: saving ? null : _save,
            child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Saqlash'),
          ),
        ),
      ),
    );
  }
}
