import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// Ilova holati: sozlamalar, tanlangan sana va filtrlar, sevimlilar, egasining tokeni.
class AppState extends ChangeNotifier {
  late SharedPreferences _p;
  final api = Api();
  AppConfig? config;
  String? configError;

  String? role; // 'renter' | 'owner'
  String? ownerPhone;
  Set<int> favorites = {};

  DateTime dateFrom = DateUtils.dateOnly(DateTime.now());
  DateTime dateTo = DateUtils.dateOnly(DateTime.now());
  int guests = 0;
  int? regionId;
  int? priceMax;
  Set<String> amenities = {};
  bool onlyFree = false;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    role = _p.getString('role');
    api.token = _p.getString('token');
    ownerPhone = _p.getString('phone');
    favorites = (_p.getStringList('fav') ?? const []).map(int.parse).toSet();
    // birinchi ochilishda dam olish kunlarini taklif qilamiz
    final now = DateUtils.dateOnly(DateTime.now());
    final toSat = (DateTime.saturday - now.weekday) % 7;
    dateFrom = now.add(Duration(days: toSat));
    dateTo = dateFrom.add(const Duration(days: 1));
    await loadConfig();
    _checkPromo();
  }

  /// Ochilishdagi e'lon: shu safar ko'rsatilishi kerakmi.
  Map<String, dynamic>? pendingPromo;

  void _checkPromo() {
    final a = config?.announcement;
    if (a == null) return;
    final id = a['id'];
    final today = isoDay(DateTime.now());
    final show = switch (a['show_mode']) {
      'once' => _p.getBool('promo_seen_$id') != true,
      'daily' => _p.getString('promo_day_$id') != today,
      _ => true,
    };
    if (show) pendingPromo = a;
  }

  void promoShown() {
    final a = pendingPromo;
    if (a == null) return;
    _p.setBool('promo_seen_${a['id']}', true);
    _p.setString('promo_day_${a['id']}', isoDay(DateTime.now()));
    pendingPromo = null;
    notifyListeners();
  }

  Future<void> loadConfig() async {
    try {
      config = await api.config();
      configError = null;
    } catch (e) {
      configError = '$e';
    }
    notifyListeners();
  }

  bool get isOwner => api.token != null;

  Future<void> setRole(String r) async {
    role = r;
    await _p.setString('role', r);
    notifyListeners();
  }

  Future<void> login(String token, String phone) async {
    api.token = token;
    ownerPhone = phone;
    await _p.setString('token', token);
    await _p.setString('phone', phone);
    await setRole('owner');
  }

  Future<void> logout() async {
    api.token = null;
    await _p.remove('token');
    await setRole('renter');
  }

  void toggleFavorite(int id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    _p.setStringList('fav', favorites.map((e) => '$e').toList());
    notifyListeners();
  }

  void setDates(DateTime a, DateTime b) {
    dateFrom = a;
    dateTo = b;
    notifyListeners();
  }

  void setFilters({int? guests, int? regionId, int? priceMax, Set<String>? amenities, bool? onlyFree, bool clearRegion = false, bool clearPrice = false}) {
    if (guests != null) this.guests = guests;
    if (regionId != null || clearRegion) this.regionId = clearRegion ? null : regionId;
    if (priceMax != null || clearPrice) this.priceMax = clearPrice ? null : priceMax;
    if (amenities != null) this.amenities = amenities;
    if (onlyFree != null) this.onlyFree = onlyFree;
    notifyListeners();
  }

  int get activeFilters => (guests > 0 ? 1 : 0) + (priceMax != null ? 1 : 0) + amenities.length + (onlyFree ? 1 : 0);

  Map<String, String> query({bool withRegion = true}) => {
        'date_from': isoDay(dateFrom),
        'date_to': isoDay(dateTo),
        if (guests > 0) 'guests': '$guests',
        if (withRegion && regionId != null) 'region': '$regionId',
        if (priceMax != null) 'price_max': '$priceMax',
        if (amenities.isNotEmpty) 'amenities': amenities.join(','),
        if (onlyFree) 'free': '1',
      };

  String get datesLabel => dateFrom == dateTo ? dayMonth(dateFrom) : '${dayMonth(dateFrom)} – ${dayMonth(dateTo)}';
}

/// Holatni pastdagi vidjetlarga yetkazadi.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
