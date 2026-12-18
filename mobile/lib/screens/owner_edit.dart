import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

/// E'lon qo'shish va tahrirlash. Egasining asosiy shartlari: yotoqlar, basseyn, bilyard,
/// tennis, kompyuter, xaritadagi joy, telefon va narx (admin paneldan majburiy qilinishi mumkin).
class OwnerEditScreen extends StatefulWidget {
  const OwnerEditScreen({super.key, this.dacha});
  final Dacha? dacha;
  @override
  State<OwnerEditScreen> createState() => _OwnerEditScreenState();
}

class _OwnerEditScreenState extends State<OwnerEditScreen> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.dacha?.title);
  late final desc = TextEditingController(text: widget.dacha?.description);
  late final phone = TextEditingController(text: widget.dacha?.phone ?? AppScope.read(context).ownerPhone);
  late final telegram = TextEditingController(text: widget.dacha?.telegram);
  late final address = TextEditingController(text: widget.dacha?.j['address']);
  late final p1 = TextEditingController(text: widget.dacha?.priceWeekday?.toString());
  late final p2 = TextEditingController(text: widget.dacha?.priceWeekend?.toString());
  late int guests = widget.dacha?.guests ?? 10, rooms = widget.dacha?.rooms ?? 3, beds = widget.dacha?.beds ?? 6, baths = widget.dacha?.bathrooms ?? 1;
  late Set<String> am = {...?widget.dacha?.amenities};
  late bool family = widget.dacha?.j['family_only'] == true;
  late bool alcohol = widget.dacha?.j['alcohol_allowed'] == true;
  late bool pets = widget.dacha?.j['pets_allowed'] == true;
  LatLng? point;
  final newPhotos = <XFile>[];
  late List<Map<String, dynamic>> oldPhotos = [for (final p in (widget.dacha?.j['photos'] ?? const [])) Map<String, dynamic>.from(p)];
  bool saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.dacha != null) point = LatLng(widget.dacha!.lat, widget.dacha!.lng);
  }

  Future<void> _pickPhotos() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1920);
    setState(() => newPhotos.addAll(files));
  }

  Future<void> _pickPoint() async {
    final r = await Navigator.of(context).push<LatLng>(MaterialPageRoute(builder: (_) => _PointPicker(initial: point)));
    if (r != null) setState(() => point = r);
  }

  Future<void> _save() async {
    final s = AppScope.read(context);
    if (!form.currentState!.validate()) return;
    if (point == null) return toast(context, 'Xaritada dacha joyini belgilang');
    final total = oldPhotos.length + newPhotos.length;
    final minPhotos = s.config?.minPhotos ?? 3;
    if (total < minPhotos) return toast(context, 'Kamida $minPhotos ta rasm qo\'shing');
    setState(() => saving = true);
    try {
      final d = await s.api.saveDacha(widget.dacha?.id, {
        'title': title.text.trim(),
        'description': desc.text.trim(),
        'phone': phone.text.trim(),
        'telegram': telegram.text.trim().replaceAll('@', ''),
        'address': address.text.trim(),
        'lat': point!.latitude,
        'lng': point!.longitude,
        'price_weekday': int.tryParse(p1.text.replaceAll(' ', '')),
        'price_weekend': int.tryParse(p2.text.replaceAll(' ', '')),
        'max_guests': guests,
        'rooms': rooms,
        'beds': beds,
        'bathrooms': baths,
        'amenities': am.toList(),
        'family_only': family,
        'alcohol_allowed': alcohol,
        'pets_allowed': pets,
      });
      if (newPhotos.isNotEmpty) await s.api.uploadPhotos(d.id, newPhotos.map((f) => f.path).toList());
      if (mounted) {
        toast(context, widget.dacha == null ? "Yuborildi! Tekshiruvdan so'ng ilovada chiqadi." : 'Saqlandi');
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
    final s = AppScope.of(context);
    final cfg = s.config;
    final priceReq = cfg?.priceRequired ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(widget.dacha == null ? "Yangi dacha" : 'Tahrirlash')),
      body: Form(
        key: form,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          _h('Rasmlar'),
          SizedBox(
            height: 96,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _addPhoto(),
              for (final p in oldPhotos)
                _thumb(Image.network(p['url'], fit: BoxFit.cover), () async {
                  await s.api.deletePhoto(widget.dacha!.id, p['id']);
                  setState(() => oldPhotos.remove(p));
                }),
              for (final f in newPhotos) _thumb(FutureBuilder(future: f.readAsBytes(), builder: (_, snap) => snap.hasData ? Image.memory(snap.data!, fit: BoxFit.cover) : const ColoredBox(color: C.line)), () => setState(() => newPhotos.remove(f))),
            ]),
          ),
          _h('Asosiy'),
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Dacha nomi'), validator: _req),
          const SizedBox(height: 10),
          TextFormField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: "Qisqacha tavsif (ixtiyoriy)")),
          _h('Joylashuv'),
          Material(
            color: point == null ? C.blueSoft : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const Icon(Icons.place_rounded, color: C.blue),
              title: Text(point == null ? 'Xaritada belgilash' : 'Joy belgilandi', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(point == null ? 'Hudud avtomatik aniqlanadi' : (widget.dacha?.place ?? 'Hudud saqlanganda aniqlanadi')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _pickPoint,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(controller: address, decoration: const InputDecoration(labelText: "Mo'ljal yoki manzil (ixtiyoriy)")),
          _h('Aloqa'),
          TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon raqam'), validator: _req),
          const SizedBox(height: 10),
          TextFormField(controller: telegram, decoration: const InputDecoration(labelText: 'Telegram username (ixtiyoriy)', prefixText: '@')),
          _h(priceReq ? 'Narx (kuniga)' : 'Narx (kuniga, ixtiyoriy)'),
          Row(children: [
            Expanded(child: _money(p1, 'Ish kunlari', priceReq)),
            const SizedBox(width: 10),
            Expanded(child: _money(p2, 'Dam olish kunlari', false)),
          ]),
          _h("Sig'imi"),
          _counter('Maksimal mehmonlar', guests, (v) => guests = v),
          _counter('Xonalar', rooms, (v) => rooms = v),
          _counter('Yotoqlar soni', beds, (v) => beds = v),
          _counter('Hammomlar', baths, (v) => baths = v),
          _h('Qulayliklar'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in cfg?.amenities ?? const [])
              FilterChip(
                avatar: Icon(amenityIcon(a.code), size: 18),
                label: Text(a.name),
                selected: am.contains(a.code),
                onSelected: (v) => setState(() => v ? am.add(a.code) : am.remove(a.code)),
              ),
          ]),
          _h('Qoidalar'),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Faqat oilalar uchun'), value: family, onChanged: (v) => setState(() => family = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Spirtli ichimlik mumkin'), value: alcohol, onChanged: (v) => setState(() => alcohol = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Uy hayvonlari mumkin'), value: pets, onChanged: (v) => setState(() => pets = v)),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: saving ? null : _save,
            child: saving ? const CircularProgressIndicator(color: Colors.white) : Text(widget.dacha == null ? 'Tekshiruvga yuborish' : 'Saqlash'),
          ),
        ),
      ),
    );
  }

  String? _req(String? v) => (v ?? '').trim().isEmpty ? "To'ldiring" : null;

  Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)));

  Widget _money(TextEditingController c, String label, bool required) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label, suffixText: "so'm"),
        validator: required ? _req : null,
      );

  Widget _counter(String label, int value, void Function(int) set) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          IconButton.outlined(onPressed: value > 0 ? () => setState(() => set(value - 1)) : null, icon: const Icon(Icons.remove)),
          SizedBox(width: 40, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
          IconButton.outlined(onPressed: () => setState(() => set(value + 1)), icon: const Icon(Icons.add)),
        ]),
      );

  Widget _addPhoto() => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InkWell(
          onTap: _pickPhotos,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 96,
            decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_a_photo_rounded, color: C.blue),
              SizedBox(height: 4),
              Text("Qo'shish", style: TextStyle(color: C.blue, fontWeight: FontWeight.w700, fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _thumb(Widget img, VoidCallback onRemove) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: SizedBox(
          width: 96,
          child: Stack(fit: StackFit.expand, children: [
            ClipRRect(borderRadius: BorderRadius.circular(14), child: img),
            Positioned(
              right: 2,
              top: 2,
              child: IconButton.filled(
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                tooltip: "O'chirish",
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 16),
              ),
            ),
          ]),
        ),
      );
}

class _PointPicker extends StatefulWidget {
  const _PointPicker({this.initial});
  final LatLng? initial;
  @override
  State<_PointPicker> createState() => _PointPickerState();
}

class _PointPickerState extends State<_PointPicker> {
  late LatLng center = widget.initial ?? const LatLng(41.55, 69.85);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dacha joyini belgilang')),
        body: Stack(children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: widget.initial == null ? 9.5 : 15,
              onPositionChanged: (pos, _) => center = pos.center,
            ),
            children: [TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'uz.dachabor.app')],
          ),
          const IgnorePointer(child: Center(child: Padding(padding: EdgeInsets.only(bottom: 40), child: Icon(Icons.location_on_rounded, size: 48, color: C.busy)))),
          const Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Card(child: Padding(padding: EdgeInsets.all(12), child: Text("Xaritani surib, qizil belgini dachangiz ustiga keltiring."))),
          ),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: FilledButton(onPressed: () => Navigator.pop(context, center), child: const Text('Shu joy')),
          ),
        ),
      );
}
