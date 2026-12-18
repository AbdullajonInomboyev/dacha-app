import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';

/// Bir oylik kalendar: band kunlar qizil, tanlangan kunlar ko'k.
/// [onTap] berilsa, egasi kunlarni bosib band/bo'sh qila oladi.
class MonthGrid extends StatelessWidget {
  const MonthGrid({super.key, required this.month, required this.busy, this.selectedFrom, this.selectedTo, this.onTap});
  final DateTime month;
  final List<BusyRange> busy;
  final DateTime? selectedFrom, selectedTo;
  final void Function(DateTime day)? onTap;

  static const _wd = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = first.weekday - 1;
    final today = DateUtils.dateOnly(DateTime.now());
    final big = onTap != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${months[month.month - 1][0].toUpperCase()}${months[month.month - 1].substring(1)} ${month.year}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: big ? 1 : 1.25,
        children: [
          for (final w in _wd) Center(child: Text(w, style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w700))),
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var day = 1; day <= days; day++) _cell(DateTime(month.year, month.month, day), today),
        ],
      ),
    ]);
  }

  Widget _cell(DateTime d, DateTime today) {
    final past = d.isBefore(today);
    final isBusy = busy.any((r) => r.contains(d));
    final sel = selectedFrom != null && !d.isBefore(selectedFrom!) && !d.isAfter(selectedTo ?? selectedFrom!);
    Color bg = onTap != null ? C.blueSoft : C.bg;
    Color fg = C.ink;
    if (isBusy) {
      bg = onTap != null ? C.busy : C.busySoft;
      fg = onTap != null ? Colors.white : const Color(0xFFB42318);
    }
    if (sel && onTap == null) {
      bg = isBusy ? C.busy : C.blue;
      fg = Colors.white;
    }
    final cell = Container(
      decoration: BoxDecoration(color: past ? Colors.transparent : bg, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Text('${d.day}',
          style: TextStyle(
            color: past ? C.muted.withValues(alpha: 0.5) : fg,
            fontWeight: FontWeight.w700,
            decoration: isBusy && onTap == null && !past ? TextDecoration.lineThrough : null,
          )),
    );
    if (onTap == null || past) return cell;
    return InkWell(borderRadius: BorderRadius.circular(10), onTap: () => onTap!(d), child: cell);
  }
}
