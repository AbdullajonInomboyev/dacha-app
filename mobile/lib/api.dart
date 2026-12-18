import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

/// Server manzili: `flutter build apk --dart-define=API_URL=https://...`
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000');

class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

final _day = DateFormat('yyyy-MM-dd');
String isoDay(DateTime d) => _day.format(d);

class Region {
  Region(this.id, this.name, this.count, this.lat, this.lng);
  final int id;
  final String name;
  final int count;
  final double? lat, lng;
  factory Region.fromJson(Map<String, dynamic> j) => Region(j['id'], j['name'], j['count'] ?? 0,
      (j['center_lat'] as num?)?.toDouble(), (j['center_lng'] as num?)?.toDouble());
}

class Amenity {
  Amenity(this.code, this.name, this.icon, this.category);
  final String code, name, icon, category;
  factory Amenity.fromJson(Map<String, dynamic> j) => Amenity(j['code'], j['name'], j['icon'] ?? '', j['category'] ?? '');
}

class AppConfig {
  AppConfig(this.settings, this.regions, this.amenities, this.announcement);
  final Map<String, dynamic> settings;
  final Map<String, dynamic>? announcement;
  String? get homeBackground => settings['home_background'];
  String? get welcomeBackground => settings['welcome_background'];
  String get primaryColor => settings['primary_color'] ?? '#1E5EFF';
  final List<Region> regions;
  final List<Amenity> amenities;
  String get homeTitle => settings['home_title'] ?? "Dam olish uchun bo'sh dacha toping";
  bool get priceRequired => settings['price_required'] == true;
  int get minPhotos => settings['min_photos'] ?? 3;
  List<Map<String, dynamic>> get banners => List<Map<String, dynamic>>.from(settings['home_banners'] ?? const []);
  Amenity? amenity(String code) => amenities.where((a) => a.code == code).firstOrNull;
}

class BusyRange {
  BusyRange(this.start, this.end, [this.note = '']);
  final DateTime start, end;
  final String note;
  factory BusyRange.fromJson(Map<String, dynamic> j) =>
      BusyRange(DateTime.parse(j['start_date']), DateTime.parse(j['end_date']), j['note'] ?? '');
  Map<String, dynamic> toJson() => {'start_date': isoDay(start), 'end_date': isoDay(end), 'note': note};
  bool contains(DateTime d) => !d.isBefore(start) && !d.isAfter(end);
}

class Dacha {
  Dacha(this.j);
  final Map<String, dynamic> j;
  int get id => j['id'];
  String get title => j['title'] ?? '';
  String get region => j['region'] ?? '';
  String get locality => j['locality'] ?? '';
  String get place => [locality, region].where((s) => s.isNotEmpty).join(', ');
  double get lat => (j['lat'] as num).toDouble();
  double get lng => (j['lng'] as num).toDouble();
  String? get cover => j['cover'];
  int? get priceWeekday => j['price_weekday'];
  int? get priceWeekend => j['price_weekend'];
  int get guests => j['max_guests'] ?? 0;
  int get rooms => j['rooms'] ?? 0;
  int get beds => j['beds'] ?? 0;
  int get bathrooms => j['bathrooms'] ?? 0;
  List<String> get amenities => List<String>.from(j['amenities'] ?? const []);
  bool get isFree => j['is_free'] == true;
  DateTime? get busyUntil => j['busy_until'] == null ? null : DateTime.parse(j['busy_until']);
  bool get isTop => j['is_top'] == true;
  bool get isVerified => j['is_verified'] == true;
  bool get isStale => j['is_stale'] == true;
  DateTime? get updatedAt => j['availability_updated_at'] == null ? null : DateTime.parse(j['availability_updated_at']).toLocal();
  // to'liq sahifa uchun
  String get description => j['description'] ?? '';
  String get phone => j['phone'] ?? '';
  String get telegram => j['telegram'] ?? '';
  List<String> get photos => [for (final p in (j['photos'] ?? const [])) p['url'] as String];
  List<BusyRange> get busy => [for (final b in (j['busy'] ?? const [])) BusyRange.fromJson(b)];
  String get status => j['status'] ?? '';
}

class Api {
  Api({this.token});
  String? token;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri _u(String path, [Map<String, String>? q]) => Uri.parse('$apiUrl/api/$path').replace(queryParameters: q);

  dynamic _decode(http.Response r) {
    final body = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 400) {
      String msg = "Xatolik (${r.statusCode})";
      if (body is Map) {
        final v = body['detail'] ?? (body.values.isNotEmpty ? body.values.first : null);
        msg = v is List ? v.join(' ') : '${v ?? msg}';
      } else if (body is List && body.isNotEmpty) {
        msg = body.first.toString();
      }
      throw ApiError(msg);
    }
    return body;
  }

  Future<dynamic> get(String path, [Map<String, String>? q]) async {
    try {
      return _decode(await http.get(_u(path, q), headers: _headers).timeout(const Duration(seconds: 20)));
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError("Internetga ulanib bo'lmadi. Qayta urinib ko'ring.");
    }
  }

  Future<dynamic> send(String method, String path, [Object? body]) async {
    final req = http.Request(method, _u(path))..headers.addAll(_headers);
    if (body != null) req.body = jsonEncode(body);
    try {
      final r = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 30)));
      return _decode(r);
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError("Internetga ulanib bo'lmadi. Qayta urinib ko'ring.");
    }
  }

  Future<AppConfig> config() async {
    final j = await get('config');
    return AppConfig(
      Map<String, dynamic>.from(j['settings']),
      [for (final r in j['regions']) Region.fromJson(r)],
      [for (final a in j['amenities']) Amenity.fromJson(a)],
      j['announcement'] == null ? null : Map<String, dynamic>.from(j['announcement']),
    );
  }

  Future<List<Dacha>> dachas(Map<String, String> q) async =>
      [for (final d in await get('dachas', q)) Dacha(Map<String, dynamic>.from(d))];

  Future<Dacha> dacha(int id, Map<String, String> q) async => Dacha(Map<String, dynamic>.from(await get('dachas/$id', q)));

  Future<void> logCall(int id) async {
    try {
      await send('POST', 'dachas/$id/call');
    } catch (_) {}
  }

  Future<void> report(int id, String reason, String text) => send('POST', 'dachas/$id/report', {'reason': reason, 'text': text});

  // --- egalar ---
  Future<Map<String, dynamic>> requestCode(String phone) async =>
      Map<String, dynamic>.from(await send('POST', 'auth/request-code', {'phone': phone}));
  Future<Map<String, dynamic>> verify(String phone, String code) async =>
      Map<String, dynamic>.from(await send('POST', 'auth/verify', {'phone': phone, 'code': code}));
  Future<List<Dacha>> myDachas() async => [for (final d in await get('my/dachas')) Dacha(Map<String, dynamic>.from(d))];
  Future<Dacha> saveDacha(int? id, Map<String, dynamic> data) async => Dacha(Map<String, dynamic>.from(
      id == null ? await send('POST', 'my/dachas', data) : await send('PATCH', 'my/dachas/$id', data)));
  Future<void> deleteDacha(int id) => send('DELETE', 'my/dachas/$id');
  Future<void> setBusy(int id, List<BusyRange> ranges) => send('PUT', 'my/dachas/$id/busy', [for (final r in ranges) r.toJson()]);
  Future<void> touch(int id) => send('POST', 'my/dachas/$id/touch');
  Future<void> deletePhoto(int id, int photoId) => send('DELETE', 'my/dachas/$id/photos/$photoId');

  Future<void> uploadPhotos(int id, List<String> paths) async {
    final req = http.MultipartRequest('POST', _u('my/dachas/$id/photos'));
    if (token != null) req.headers['Authorization'] = 'Token $token';
    for (final p in paths) {
      req.files.add(await http.MultipartFile.fromPath('images', p));
    }
    _decode(await http.Response.fromStream(await req.send()));
  }

  Future<void> deleteAccount() => send('DELETE', 'auth/me/delete');
}

final _money = NumberFormat.decimalPattern('ru');
String som(int? v) => v == null ? "Narxni so'rang" : "${_money.format(v)} so'm";
String somShort(int? v) {
  if (v == null) return '?';
  if (v >= 1000000) {
    final m = v / 1000000;
    return "${m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toStringAsFixed(1)} mln";
  }
  return "${(v / 1000).round()} ming";
}

const months = ['yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun', 'iyul', 'avgust', 'sentabr', 'oktabr', 'noyabr', 'dekabr'];
String dayMonth(DateTime d) => '${d.day}-${months[d.month - 1]}';
