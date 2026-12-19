import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets.dart';

/// "Yo'lga chiqish": dachaga navigator, xarita yoki taksi orqali borish.
/// Avval ilovaning o'zi ochiladi, o'rnatilmagan bo'lsa veb-versiya yoki do'kon sahifasi.
Future<void> showRouteSheet(BuildContext context, {required double lat, required double lng, required String title}) {
  final options = <_RouteOption>[
    _RouteOption(Icons.navigation_rounded, 'Yandex Navigator', 'Ovozli yo\'l ko\'rsatish',
        'yandexnavi://build_route_on_map?lat_to=$lat&lon_to=$lng', 'https://yandex.uz/maps/?rtext=~$lat,$lng&rtt=auto'),
    _RouteOption(Icons.map_rounded, 'Yandex Xaritalar', 'Marshrut va tirbandliklar',
        'yandexmaps://maps.yandex.ru/?rtext=~$lat,$lng&rtt=auto', 'https://yandex.uz/maps/?rtext=~$lat,$lng&rtt=auto'),
    _RouteOption(Icons.local_taxi_rounded, 'Yandex Go', 'Dachagacha taksi chaqirish',
        'yandextaxi://route?end-lat=$lat&end-lon=$lng', 'https://play.google.com/store/apps/details?id=ru.yandex.taxi'),
    _RouteOption(Icons.directions_car_rounded, 'Google Maps', 'Google navigatori',
        'google.navigation:q=$lat,$lng', 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
  ];
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('Yo\'lga chiqish: $title', style: Theme.of(sheet).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        for (final o in options)
          ListTile(
            leading: CircleAvatar(child: Icon(o.icon)),
            title: Text(o.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(o.hint),
            onTap: () async {
              Navigator.pop(sheet);
              await _launch(context, o);
            },
          ),
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.copy_rounded)),
          title: const Text('Koordinatani nusxalash', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('$lat, $lng'),
          onTap: () async {
            Navigator.pop(sheet);
            await Clipboard.setData(ClipboardData(text: '$lat, $lng'));
            if (context.mounted) toast(context, 'Nusxalandi');
          },
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

Future<void> _launch(BuildContext context, _RouteOption o) async {
  try {
    if (await launchUrl(Uri.parse(o.app), mode: LaunchMode.externalNonBrowserApplication)) return;
  } catch (_) {}
  try {
    if (await launchUrl(Uri.parse(o.web), mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) toast(context, "Ochib bo'lmadi");
}

class _RouteOption {
  const _RouteOption(this.icon, this.name, this.hint, this.app, this.web);
  final IconData icon;
  final String name, hint, app, web;
}
