// =============================================================================
//  firestore_service.dart – ALL Firestore code of the customer app.
//
//  One small repository class per collection, grouped in FirestoreService:
//
//      FirestoreService
//        ├─ properties     PropertyRepository       (read)
//        ├─ users          UserRepository           (create / read / update)
//        ├─ bookings       BookingRepository        (create / read / update)
//        └─ notifications  NotificationRepository   (read / update)
//
//  The admin app uses the SAME collections and field names.
//  
// =============================================================================

import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
// used for hashing passwords
import 'package:crypto/crypto.dart';
import '../model/models.dart';

/// Collection names – must be identical in the admin app.
class Col {
  static const properties = 'properties';
  static const users = 'users';
  static const bookings = 'bookings';
  static const notifications = 'notifications';
}

/// Salted SHA-256 so passwords are never stored as plain text.
/// (Still a client-side scheme – for production use Firebase Auth.)
class PasswordHasher {
  static String newSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();
}

/// Base class: holds the database and a few shared helpers.
abstract class Repository {
  Repository(this.db);// recive firestore db 
  final FirebaseFirestore db;

// shortcut instead of writing db.collection('properties')
  CollectionReference<Map<String, dynamic>> col(String name) =>
      db.collection(name);

  /// Updates every document of [collection] whose [field] equals [value].
  Future<void> updateWhere(String collection, String field, Object value,
      Map<String, dynamic> data) async {
    final snap = await col(collection).where(field, isEqualTo: value).get();
    for (var i = 0; i < snap.docs.length; i += 400) {
      final batch = db.batch();
      for (final d in snap.docs.skip(i).take(400)) {
        batch.update(d.reference, data);// reference to the document and update it with the new data
      }
      await batch.commit();
    }
  }
}

// -----------------------------------------------------------------------------
class PropertyRepository extends Repository {
  PropertyRepository(super.db);

  /// Live list of the listings customers may see (status == active).
  Stream<List<Property>> watchActive() =>
      col(Col.properties).where('status', isEqualTo: 'active').snapshots().map(
            (s) => s.docs.map(Property.fromDoc).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
              //means newest first (descending order).
          );
}

// -----------------------------------------------------------------------------
class UserRepository extends Repository {
  UserRepository(super.db);

  CollectionReference<Map<String, dynamic>> get _c => col(Col.users);

  Future<UserAccount?> getById(String id) async {
    final d = await _c.doc(id).get();
    return d.exists ? UserAccount.fromDoc(d) : null;
  }

  Future<UserAccount?> findByEmail(String email) async {
    final q = await _c.where('email', isEqualTo: email).limit(1).get();
    return q.docs.isEmpty ? null : UserAccount.fromDoc(q.docs.first);
  }

  Future<UserAccount> create(UserAccount u) async {
    final ref = _c.doc();
    await ref.set({
      ...u.toMap(),
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return u.withId(ref.id);
  }

  Future<void> update(String id, Map<String, dynamic> data) =>
      _c.doc(id).update(data);
}

// -----------------------------------------------------------------------------
class BookingRepository extends Repository {
  BookingRepository(super.db);

  CollectionReference<Map<String, dynamic>> get _c => col(Col.bookings);

  /// Live list of one customer's bookings (latest visit first).
  Stream<List<Booking>> watchForUser(String email) =>
      _c.where('userEmail', isEqualTo: email).snapshots().map(
            (s) => s.docs.map(Booking.fromDoc).toList()
              ..sort((a, b) => b.date.compareTo(a.date)),
          );

  Future<Booking> add(Booking b) async {
    final ref = _c.doc();
    await ref.set({...b.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    return b.withId(ref.id);
  }

  Future<void> setStatus(String id, BookingStatus s) =>
      _c.doc(id).update({'status': s.name});
}

// -----------------------------------------------------------------------------
class NotificationRepository extends Repository {
  NotificationRepository(super.db);

  Stream<List<AppNotification>> watchForEmail(String email) =>
      col(Col.notifications)
          .where('userEmail', isEqualTo: email)
          .snapshots()
          .map((s) => s.docs.map(AppNotification.fromDoc).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Future<void> markRead(Iterable<String> ids) async {
    final batch = db.batch();
    for (final id in ids) {
      batch.update(col(Col.notifications).doc(id), {'read': true});
    }
    await batch.commit();
  }
}

// -----------------------------------------------------------------------------
/// Entry point used by AppState.
class FirestoreService {
  FirestoreService(FirebaseFirestore db)
      : properties = PropertyRepository(db),
        users = UserRepository(db),
        bookings = BookingRepository(db),
        notifications = NotificationRepository(db);

  final PropertyRepository properties;
  final UserRepository users;
  final BookingRepository bookings;
  final NotificationRepository notifications;

  /// When a customer edits name / phone / email, copy the change to
  /// everything that stores a copy of it (bookings, notifications).
  Future<void> syncContact({
    required String oldEmail,
    required String newEmail,
    required String name,
    required String phone,
  }) async {
    await bookings.updateWhere(Col.bookings, 'userEmail', oldEmail,
        {'userEmail': newEmail, 'customerName': name, 'phone': phone});
    if (oldEmail != newEmail) {
      await notifications.updateWhere(
          Col.notifications, 'userEmail', oldEmail, {'userEmail': newEmail});
    }
  }
}
