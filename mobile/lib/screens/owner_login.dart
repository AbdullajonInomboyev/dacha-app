import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class OwnerLoginScreen extends StatefulWidget {
  const OwnerLoginScreen({super.key});
  @override
  State<OwnerLoginScreen> createState() => _OwnerLoginScreenState();
}

class _OwnerLoginScreenState extends State<OwnerLoginScreen> {
  final phone = TextEditingController(text: '+998 ');
  final code = TextEditingController();
  String? sentTo;
  bool busy = false;

  Future<void> _send() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await s.api.requestCode(phone.text);
      setState(() => sentTo = r['phone']);
      if (r['debug_code'] != null && mounted) toast(context, 'Sinov rejimi: kod ${r['debug_code']}');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _verify() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await s.api.verify(sentTo!, code.text.trim());
      await s.login(r['token'], r['phone']);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Orqaga', onPressed: () => s.setRole('renter'), icon: const Icon(Icons.arrow_back_rounded)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
        const Icon(Icons.key_rounded, size: 44, color: C.blue),
        const SizedBox(height: 16),
        const Text('Dacha egasi sifatida kirish', style: TextStyle(fontSize: 28, height: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text("Telefon raqamingizga kod yuboramiz. Shundan keyin dachangizni e'lon qilib, band kunlarni belgilay olasiz.",
            style: TextStyle(color: C.muted, height: 1.45)),
        const SizedBox(height: 24),
        TextField(
          controller: phone,
          enabled: sentTo == null,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
          decoration: const InputDecoration(labelText: 'Telefon raqam', prefixIcon: Icon(Icons.phone_rounded)),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        if (sentTo != null) ...[
          const SizedBox(height: 14),
          TextField(
            controller: code,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: const InputDecoration(labelText: 'SMS kod', prefixIcon: Icon(Icons.lock_rounded), counterText: ''),
            style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.w800),
            onChanged: (v) {
              if (v.length == 4) _verify();
            },
          ),
          TextButton(onPressed: busy ? null : () => setState(() => sentTo = null), child: const Text("Raqamni o'zgartirish")),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy ? null : (sentTo == null ? _send : _verify),
          child: busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : Text(sentTo == null ? 'Kod olish' : 'Kirish'),
        ),
      ]),
    );
  }
}
