// =============================================================================
//  app_state.dart – the single state object of the customer app.
//
//  UI widgets read from `appState` and call its methods. AppState talks to
//  Firestore ONLY through FirestoreService (firestore_service.dart).
//
//  Stored on the phone (shared_preferences): the favorites and the
//  "remember me" session. Everything else lives in Firestore.
// =============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/firestore_service.dart';
import '../model/models.dart';

class AppState extends ChangeNotifier {
  // Created on first use, i.e. after Firebase has been initialised in main().
  late final FirestoreService _data = FirestoreService(FirebaseFirestore.instance);
  SharedPreferences? _prefs;

  // ---- navigation / discover ----
  int tab = 0; // 0 Home, 1 Discover, 2 Favorite, 3 Account
  String filter = 'All';
  String query = '';

  // ---- properties (live from Firestore) ----
  List<Property> properties = const [];
  bool loadingProperties = true;
  String? loadError;

  // ---- favorites (kept on the phone) ----
  final Set<String> favorites = {};

  // ---- logged-in customer + his live data ----
  UserAccount? user; // null = guest
  List<Booking> _bookings = const [];
  List<AppNotification> _notifications = const [];

  StreamSubscription<List<Property>>? _propertiesSub;
  StreamSubscription<List<Booking>>? _bookingsSub;
  StreamSubscription<List<AppNotification>>? _notificationsSub;

  // ---- convenient getters ----
  bool get isLoggedIn => user != null;
  String get name => user?.name ?? '';
  String get email => user?.email ?? '';
  String get phone => user?.phone ?? '';
  bool get notifications => user?.notifications ?? true;

  List<Booking> get myBookings => _bookings;
  List<AppNotification> get notificationItems => _notifications;

  Property? propertyById(String id) =>
      properties.where((p) => p.id == id).firstOrNull;

  bool isFav(String id) => favorites.contains(id);
  List<Property> get favoriteProperties =>
      properties.where((p) => favorites.contains(p.id)).toList();
  int get favoriteCount => favoriteProperties.length;

  // ---------------------------------------------------------------------------
  // start-up
  // ---------------------------------------------------------------------------
  Future<void> load() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      favorites
        ..clear()
        ..addAll(p.getStringList('fav') ?? []);
    } catch (_) {
      // storage problem: start empty
    }
    _listenToProperties();
    unawaited(_restoreSession()); // "remember me" – does not block start-up
  }

  void _listenToProperties() {
    _propertiesSub?.cancel();
    _propertiesSub = _data.properties.watchActive().listen(
      (list) {
        properties = list;
        loadingProperties = false;
        loadError = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Firestore (properties): $e');
        loadingProperties = false;
        loadError = 'Could not load properties.';
        notifyListeners();
      },
    );
  }

  Future<void> _restoreSession() async {
    final id = _prefs?.getString('session');
    if (id == null) return;
    try {
      final u = await _data.users.getById(id);
      if (u != null) {
        _startSession(u);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Firestore (restore session): $e');
    }
  }

  /// Sets the user and (re)starts the live queries that depend on his email.
  void _startSession(UserAccount u) {
    user = u;
    _listenToUserData();
  }

  void _listenToUserData() {
    final e = user?.email;
    _stopListeningToUserData();
    if (e == null) return;
    _bookingsSub = _data.bookings.watchForUser(e).listen((l) {
      _bookings = l;
      notifyListeners();
    }, onError: (Object x) => debugPrint('Firestore (bookings): $x'));
    _notificationsSub = _data.notifications.watchForEmail(e).listen((l) {
      _notifications = l;
      notifyListeners();
    }, onError: (Object x) => debugPrint('Firestore (notifications): $x'));
  }

  void _stopListeningToUserData() {
    _bookingsSub?.cancel();
    _notificationsSub?.cancel();
    _bookingsSub = _notificationsSub = null;
  }

  // ---------------------------------------------------------------------------
  // navigation helpers
  // ---------------------------------------------------------------------------
  void go(int i, {String? filter, String? query}) {
    tab = i;
    if (filter != null) this.filter = filter;
    if (query != null) this.query = query;
    notifyListeners();
  }

  void setFilter(String f) {
    filter = f;
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // favorites
  // ---------------------------------------------------------------------------
  void toggleFav(String id) {
    if (!favorites.remove(id)) favorites.add(id);
    _prefs?.setStringList('fav', favorites.toList());
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // accounts (stored in the `users` collection)
  // ---------------------------------------------------------------------------

  /// Returns an error message, or null on success.
  Future<String?> login(String email, String password,
      {bool remember = true}) async {
    try {
      final e = email.trim().toLowerCase();
      final u = await _data.users.findByEmail(e);
      if (u == null || u.passHash != PasswordHasher.hash(password, u.salt)) {
        return 'Incorrect email or password.';
      }
      _startSession(u);
      if (remember) {
        await _prefs?.setString('session', u.id);
      } else {
        await _prefs?.remove('session');
      }
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Firestore (login): $e');
      return 'Could not reach the server. Please try again.';
    }
  }

  /// Google sign-in (Firebase Auth). Web uses a pop-up, Android/iOS use the
  /// provider flow. Google only proves WHO the person is: the app session is
  /// still the Firestore `users` document (found by email, or created here).
  /// Returns an error message, or null on success.
  Future<String?> loginWithGoogle() async {
    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({'prompt': 'select_account'});
      final cred = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(provider)
          : await FirebaseAuth.instance.signInWithProvider(provider);

      final g = cred.user;
      final e = (g?.email ?? '').trim().toLowerCase();
      if (e.isEmpty) {
        await FirebaseAuth.instance.signOut();
        return 'Google did not return an email address.';
      }

      var u = await _data.users.findByEmail(e);
      if (u == null) {
        // first time with Google: create the customer account.
        // A random password is stored, so only Google can open this account.
        final salt = PasswordHasher.newSalt();
        final shown = (g?.displayName ?? '').trim();
        u = await _data.users.create(UserAccount(
          id: '',
          email: e,
          name: shown.isNotEmpty ? shown : e.split('@').first,
          phone: '',
          passHash: PasswordHasher.hash(PasswordHasher.newSalt(), salt),
          salt: salt,
          avatar: math.Random(e.hashCode).nextInt(4),
        ));
      }

      _startSession(u);
      await _prefs?.setString('session', u.id);
      // the app uses its own session, Firebase Auth is not needed any more
      await FirebaseAuth.instance.signOut();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (ex) {
      debugPrint('Google sign-in: ${ex.code} ${ex.message}');
      const cancelled = {
        'popup-closed-by-user',
        'cancelled-popup-request',
        'web-context-canceled',
        'canceled',
        'user-cancelled',
      };
      if (cancelled.contains(ex.code)) return 'Google sign-in was cancelled.';
      return 'Google sign-in failed (${ex.code}).';
    } catch (e) {
      debugPrint('Google sign-in: $e');
      return 'Google sign-in failed. Please try again.';
    }
  }

  /// Creates the account and logs in. Returns an error message, or null.
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final e = email.trim().toLowerCase();
      if (await _data.users.findByEmail(e) != null) {
        return 'An account with this email already exists.';
      }
      final salt = PasswordHasher.newSalt();
      final u = await _data.users.create(UserAccount(
        id: '',
        email: e,
        name: name.trim(),
        phone: phone.trim(),
        passHash: PasswordHasher.hash(password, salt),
        salt: salt,
        avatar: math.Random(e.hashCode).nextInt(4),
      ));
      _startSession(u);
      await _prefs?.setString('session', u.id);
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Firestore (register): $e');
      return 'Could not reach the server. Please try again.';
    }
  }

  void logout() {
    _stopListeningToUserData();
    user = null;
    _bookings = const [];
    _notifications = const [];
    _prefs?.remove('session');
    notifyListeners();
  }

  /// Checks that the email has an account. Nothing is really sent – a real
  /// reset mail needs an email service (e.g. Firebase Auth).
  Future<bool> resetPassword(String email) async {
    try {
      return await _data.users.findByEmail(email.trim().toLowerCase()) != null;
    } catch (_) {
      return false;
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> updateProfile({
    required String name,
    required String email,
    required String phone,
    required int avatar,
  }) async {
    final u = user;
    if (u == null) return 'Please log in first.';
    try {
      final e = email.trim().toLowerCase();
      final old = u.email;
      if (e != old && await _data.users.findByEmail(e) != null) {
        return 'This email is used by another account.';
      }
      final n = name.trim(), p = phone.trim();
      await _data.users.update(u.id,
          {'name': n, 'email': e, 'phone': p, 'avatar': avatar});
      await _data.syncContact(oldEmail: old, newEmail: e, name: n, phone: p);
      u
        ..name = n
        ..email = e
        ..phone = p
        ..avatar = avatar;
      if (e != old) _listenToUserData(); // queries are keyed by email
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Firestore (update profile): $e');
      return 'Could not save. Please try again.';
    }
  }

  Future<void> setNotifications(bool v) async {
    final u = user;
    if (u == null) return;
    u.notifications = v;
    notifyListeners();
    try {
      await _data.users.update(u.id, {'notifications': v});
    } catch (e) {
      debugPrint('Firestore (notifications switch): $e');
    }
  }

  // ---------------------------------------------------------------------------
  // bookings
  // ---------------------------------------------------------------------------
  Future<Booking> addBooking(
      Property p, DateTime date, String time, String note) {
    final u = user!;
    return _data.bookings.add(Booking(
      id: '',
      userEmail: u.email,
      customerName: u.name,
      phone: u.phone,
      propertyId: p.id,
      propertyTitle: p.title,
      propertyImage: p.image,
      date: date,
      time: time,
      note: note,
    ));
  }

  Future<void> cancelBooking(String id) async {
    try {
      await _data.bookings.setStatus(id, BookingStatus.cancelled);
    } catch (e) {
      debugPrint('Firestore (cancel booking): $e');
    }
  }

  // ---------------------------------------------------------------------------
  // notifications
  // ---------------------------------------------------------------------------
  /// Called when the notifications page is closed.
  Future<void> markNotificationsRead() async {
    final unread = _notifications.where((n) => !n.read).map((n) => n.id);
    if (unread.isEmpty) return;
    try {
      await _data.notifications.markRead(unread);
    } catch (e) {
      debugPrint('Firestore (mark read): $e');
    }
  }
}

final AppState appState = AppState();