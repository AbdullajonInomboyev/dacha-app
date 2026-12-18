import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import '../widgets.dart';
import 'detail.dart';

/// Ilova ochilganda ko'rsatiladigan to'liq ekranli e'lon (admin paneldan boshqariladi).
class PromoScreen extends StatefulWidget {
  const PromoScreen({super.key, required this.promo});
  final Map<String, dynamic> promo;
  @override
  State<PromoScreen> createState() => _PromoScreenState();
}

class _PromoScreenState extends State<PromoScreen> {
  late int left = (widget.promo['seconds'] as int?) ?? 5;
  Timer? t;

  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= 1) {
        _close();
      } else {
        setState(() => left -= 1);
      }
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void _close() {
    t?.cancel();
    AppScope.read(context).promoShown();
  }

  Future<void> _button() async {
    final url = '${widget.promo['button_url'] ?? ''}'.trim();
    final nav = Navigator.of(context);
    _close();
    if (url.startsWith('dacha:')) {
      final id = int.tryParse(url.substring(6));
      if (id != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => nav.push(MaterialPageRoute(builder: (_) => DetailScreen(id: id))));
      }
    } else if (url.isNotEmpty) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.promo;
    final title = '${p['title'] ?? ''}';
    final text = '${p['text'] ?? ''}';
    final btn = '${p['button_text'] ?? ''}';
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (p['image'] != null) Photo(p['image']),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black26, Colors.transparent, Colors.black87], stops: [0, 0.45, 1]),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  style: TextButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white, shape: const StadiumBorder()),
                  onPressed: _close,
                  child: Text("O'tkazib yuborish · $left"),
                ),
              ),
              const Spacer(),
              if (title.isNotEmpty) Text(title, style: const TextStyle(color: Colors.white, fontSize: 32, height: 1.1, fontWeight: FontWeight.w900)),
              if (text.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(text, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.45)),
              ],
              if (btn.isNotEmpty) ...[
                const SizedBox(height: 20),
                FilledButton(onPressed: _button, child: Text(btn)),
              ],
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ]),
    );
  }
}
