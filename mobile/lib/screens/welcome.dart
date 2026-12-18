import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: C.blue,
      body: Stack(children: [
        if (s.config?.welcomeBackground != null) ...[
          Positioned.fill(child: Photo(s.config!.welcomeBackground)),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent, Colors.black26]),
              ),
            ),
          ),
        ] else
          const Positioned.fill(child: _Landscape()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.cottage_rounded, color: Colors.white, size: 30),
                SizedBox(width: 8),
                Text('DachaBor', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 28),
              Text(s.config?.homeTitle ?? "Dam olish uchun bo'sh dacha toping",
                  style: const TextStyle(color: Colors.white, fontSize: 36, height: 1.08, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              const Text("Xaritada qaysi dacha bo'sh, qaysi biri band, bir qarashda ko'ring.",
                  style: TextStyle(color: Color(0xFFE3EBFF), fontSize: 16, height: 1.45)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
                child: Column(children: [
                  FilledButton.icon(
                    onPressed: () => s.setRole('renter'),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Dacha qidiryapman'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    onPressed: () => s.setRole('owner'),
                    icon: const Icon(Icons.key_rounded),
                    label: const Text('Men dacha egasiman'),
                  ),
                  const SizedBox(height: 10),
                  const Text("Qidirish uchun ro'yxatdan o'tish shart emas", style: TextStyle(color: C.muted, fontSize: 13)),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Tog'lar, ko'l va dacha: rasmsiz ham chiroyli fon.
class _Landscape extends StatelessWidget {
  const _Landscape();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _LandscapePainter());
}

class _LandscapePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1747D1), Color(0xFF4F8BFF)]).createShader(Offset.zero & s));
    Path hills(double y, List<double> pts) {
      final p = Path()..moveTo(0, h);
      for (var i = 0; i < pts.length; i++) {
        p.lineTo(w * i / (pts.length - 1), y - pts[i] * h * 0.18);
      }
      return p
        ..lineTo(w, h)
        ..close();
    }
    c.drawPath(hills(h * 0.62, [0.2, 0.9, 0.5, 1.2, 0.6, 1.0, 0.3]), Paint()..color = const Color(0xFF3A6FE6));
    c.drawPath(hills(h * 0.68, [0.1, 0.5, 0.25, 0.7, 0.35, 0.55, 0.2]), Paint()..color = const Color(0xFF2A5CD4));
    c.drawRect(Rect.fromLTWH(0, h * 0.66, w, h * 0.34), Paint()..color = const Color(0xFF3AA36B));
    c.drawOval(Rect.fromLTWH(w * 0.45, h * 0.665, w * 0.7, h * 0.05), Paint()..color = const Color(0xFF5CC0F2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
