// =============================================================================
//  store.dart – the single state object of the admin app.
//
//  Pages read from `store` and call its methods. The store talks to
//  Firestore ONLY through FirestoreService / CloudinaryService (services.dart).
//  Lists are live: Firestore pushes every change into them.
// =============================================================================

import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'brain.dart';
import 'classes.dart';
import 'services.dart';

class AdminStore extends ChangeNotifier {
  // Created on first use, i.e. after Firebase has been initialised in main().
  late final FirestoreService _data = FirestoreService(FirebaseFirestore.instance);
  final CloudinaryService _cloudinary = CloudinaryService();

  // ---- session / navigation ----
  bool loggedIn = false;
  int page = 0; // 0 Dashboard … 5 Settings
  AdminAccount? _admin;

  // ---- live data ----
  List<AdminProperty> properties = const [];
  List<AdminBooking> bookings = const [];
  List<Customer> customers = const [];

  final List<StreamSubscription<dynamic>> _subs = [];

  // ---- admin profile + settings (stored in the `admins` document) ----
  String get adminName => _admin?.name ?? '';
  String get adminUser => _admin?.username ?? '';
  String get adminEmail => _admin?.email ?? '';
  String get adminPhone => _admin?.phone ?? '';
  String get adminRole => _admin?.role ?? '';
  int get adminAvatar => _admin?.avatar ?? -1;
  bool get notifications => _admin?.notifications ?? true;
  bool get emailAlerts => _admin?.emailAlerts ?? true;
  bool get darkMode => _admin?.darkMode ?? false;
  String get language => _admin?.language ?? 'English';

  // ---------------------------------------------------------------------------
  // login / logout
  // ---------------------------------------------------------------------------

  /// Returns an error message, or null on success.
  Future<String?> login(String user, String pass) async {
    try {
      await _data.admins.ensureFirstAdmin();
      return await tryAdminLogin(user, pass) ? null : 'Wrong username or password.';
    } catch (e) {
      debugPrint('Firestore (admin login): $e');
      return 'Could not reach the server. Please try again.';
    }
  }

  /// Used by the shared login page: true if these credentials belong to an admin.
  Future<bool> tryAdminLogin(String user, String pass) async {
    final a = await _data.admins.findByUsername(user.trim());
    if (a == null || a.passHash != PasswordHasher.hash(pass, a.salt)) return false;
    _admin = a;
    _listen();
    loggedIn = true;
    page = 0;
    notifyListeners();
    return true;
  }

  void logout() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    properties = const [];
    bookings = const [];
    customers = const [];
    _admin = null;
    loggedIn = false;
    notifyListeners();
  }

  void _listen() {
    void on<T>(Stream<List<T>> stream, String label, void Function(List<T>) set) {
      _subs.add(stream.listen((l) {
        set(l);
        notifyListeners();
      }, onError: (Object e) => debugPrint('Firestore ($label): $e')));
    }

    on(_data.properties.watchAll(), 'properties', (l) => properties = l);
    on(_data.bookings.watchAll(), 'bookings', (l) => bookings = l);
    on(_data.customers.watchAll(), 'customers', (l) => customers = l);
  }

  void go(int i) {
    page = i;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // dashboard numbers (all computed from the live lists)
  // ---------------------------------------------------------------------------
  int get totalProperties => properties.length;
  int get activeListings => properties.where((p) => p.status == PStatus.active).length;
  int get bookingsToday {
    final n = DateTime.now();
    return bookings.where((b) => sameDay(b.date, n)).length;
  }

  int get totalUsers => customers.length;

  /// "+12%" – items added in the last 30 days compared with what existed before.
  String _monthGrowth(Iterable<DateTime> created) {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final all = created.toList();
    final recent = all.where((d) => d.isAfter(cutoff)).length;
    return pct(recent, all.length - recent);
  }

  String get propertiesTrend => _monthGrowth(properties.map((p) => p.createdAt));
  String get activeTrend => _monthGrowth(properties.where((p) => p.status == PStatus.active).map((p) => p.createdAt));
  String get usersTrend => _monthGrowth(customers.map((c) => c.joined));
  String get bookingsTrend {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return pct(bookingsToday, bookings.where((b) => sameDay(b.date, y)).length);
  }

  /// Booking requests received on Mon … Sun of the current week.
  List<double> get bookingsThisWeek {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final out = List<double>.filled(7, 0);
    for (final b in bookings) {
      final i = b.createdAt.difference(monday).inDays;
      if (!b.createdAt.isBefore(monday) && i >= 0 && i < 7) out[i]++;
    }
    return out;
  }

  /// First day of each of the last 6 months (oldest first).
  List<DateTime> get lastSixMonths {
    final n = DateTime.now();
    return [for (var i = 5; i >= 0; i--) DateTime(n.year, n.month - i)];
  }

  /// Total price of properties marked "Sold" in each of the last 6 months, in thousands.
  List<double> get soldValueByMonth => [
        for (final m in lastSixMonths)
          properties
                  .where((p) => p.status == PStatus.sold && p.soldAt != null && p.soldAt!.year == m.year && p.soldAt!.month == m.month)
                  .fold<int>(0, (s, p) => s + p.price) /
              1000,
      ];

  // ---------------------------------------------------------------------------
  // properties
  // ---------------------------------------------------------------------------

  /// Uploads the picked photo to Cloudinary and returns its URL.
  Future<String> uploadPhoto(Uint8List bytes, String filename) => _cloudinary.uploadImage(bytes, filename: filename);

  Future<void> saveProperty(AdminProperty p) {
    p.soldAt = p.status == PStatus.sold ? (p.soldAt ?? DateTime.now()) : null;
    return _data.properties.save(p);
  }

  Future<void> deleteProperty(AdminProperty p) => _data.properties.delete(p.id);

  Future<void> restoreProperty(AdminProperty p) => _data.properties.restore(p);

  // ---------------------------------------------------------------------------
  // bookings
  // ---------------------------------------------------------------------------
  Future<void> setBooking(AdminBooking b, BStatus s) async {
    if (b.status == s) return;
    await _data.bookings.setStatus(b.id, s);
    if (b.userEmail.isNotEmpty && s != BStatus.pending) {
      await _data.notifications.notifyBooking(b, s); // shows up in the customer app
    }
  }

  // ---------------------------------------------------------------------------
  // profile + settings
  // ---------------------------------------------------------------------------
  Future<void> updateProfile({required String name, required String email, required String phone, required int avatar}) async {
    final a = _admin;
    if (a == null) return;
    a
      ..name = name
      ..email = email
      ..phone = phone
      ..avatar = avatar;
    notifyListeners();
    await _data.admins.update(a.id, {'name': name, 'email': email, 'phone': phone, 'avatar': avatar});
  }

  Future<void> setSetting({bool? notif, bool? mail, bool? dark, String? lang}) async {
    final a = _admin;
    if (a == null) return;
    if (notif != null) a.notifications = notif;
    if (mail != null) a.emailAlerts = mail;
    if (dark != null) a.darkMode = dark;
    if (lang != null) a.language = lang;
    notifyListeners();
    try {
      await _data.admins.update(a.id, {
        'notifications': a.notifications,
        'emailAlerts': a.emailAlerts,
        'darkMode': a.darkMode,
        'language': a.language,
      });
    } catch (e) {
      debugPrint('Firestore (settings): $e');
    }
  }
}

final AdminStore store = AdminStore();
