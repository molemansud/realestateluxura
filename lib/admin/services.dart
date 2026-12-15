// =============================================================================
//  services.dart – ALL Firestore + Cloudinary code of the admin app.
//
//  FirestoreService
//    ├─ admins         AdminAccountRepository   (login, profile, settings)
//    ├─ properties     PropertyRepository       (create / read / update / delete)
//    ├─ bookings       BookingRepository        (read / update status)
//    ├─ customers      CustomerRepository       (read)
//    └─ notifications  NotificationRepository   (create – customer app reads them)
//
//  CloudinaryService uploads a property photo and returns its URL.
//  Only that URL is saved in Firestore.
//
//  The customer app uses the SAME collections and field names.
//  Queries are sorted in Dart, so no composite Firestore index is needed.
// =============================================================================

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../admin/brain.dart';
import '../admin/classes.dart';

// ---- CLOUDINARY SETTINGS (fill in yours) -------------------------------------
// Create an UNSIGNED upload preset in Cloudinary > Settings > Upload.
const String kCloudinaryCloudName = 'vsggtx0j';
const String kCloudinaryUploadPreset = 'luxora_upload';
const String kCloudinaryFolder = 'luxora/properties';

/// Collection names – must be identical in the customer app.
class Col {
  static const admins = 'admins';
  static const properties = 'properties';
  static const users = 'users';
  static const bookings = 'bookings';
  static const notifications = 'notifications';
}

class PasswordHasher {
  static String newSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String hash(String password, String salt) => sha256.convert(utf8.encode('$salt:$password')).toString();
}

abstract class Repository {
  Repository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> col(String name) => db.collection(name);
}

// -----------------------------------------------------------------------------
class AdminAccountRepository extends Repository {
  AdminAccountRepository(super.db);

  CollectionReference<Map<String, dynamic>> get _c => col(Col.admins);

  /// First start only: when there is no admin yet, create one
  /// (username `admin`, password `123456`). Change it in Firestore afterwards.
  Future<void> ensureFirstAdmin() async {
    final any = await _c.limit(1).get();
    if (any.docs.isNotEmpty) return;
    final salt = PasswordHasher.newSalt();
    await _c.doc().set({
      'username': 'admin',
      'passHash': PasswordHasher.hash('123456', salt),
      'salt': salt,
      'name': 'Admin Luxora',
      'email': 'admin@luxora.com',
      'phone': '+218 91 000 0000',
      'role': 'Super Administrator',
      'avatar': -1,
      'notifications': true,
      'emailAlerts': true,
      'darkMode': false,
      'language': 'English',
    });
  }

  Future<AdminAccount?> findByUsername(String username) async {
    final q = await _c.where('username', isEqualTo: username).limit(1).get();
    return q.docs.isEmpty ? null : AdminAccount.fromDoc(q.docs.first);
  }

  Future<void> update(String id, Map<String, dynamic> data) => _c.doc(id).update(data);
}

// -----------------------------------------------------------------------------
class PropertyRepository extends Repository {
  PropertyRepository(super.db);

  CollectionReference<Map<String, dynamic>> get _c => col(Col.properties);

  /// Live list, newest first.
  Stream<List<AdminProperty>> watchAll() => _c.snapshots().map(
        (s) => s.docs.map(AdminProperty.fromDoc).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  /// Creates (empty id) or updates a property. Returns its id.
  Future<String> save(AdminProperty p) async {
    final data = {...p.toMap(), 'updatedAt': FieldValue.serverTimestamp()};
    if (p.id.isEmpty) {
      final ref = _c.doc();
      await ref.set({...data, 'createdAt': FieldValue.serverTimestamp()});
      return ref.id;
    }
    await _c.doc(p.id).set(data, SetOptions(merge: true));
    return p.id;
  }

  Future<void> delete(String id) => _c.doc(id).delete();

  /// Used by the "UNDO" button after a delete: writes the same document back.
  Future<void> restore(AdminProperty p) =>
      _c.doc(p.id).set({...p.toMap(), 'createdAt': Timestamp.fromDate(p.createdAt), 'updatedAt': FieldValue.serverTimestamp()});
}

// -----------------------------------------------------------------------------
class BookingRepository extends Repository {
  BookingRepository(super.db);

  CollectionReference<Map<String, dynamic>> get _c => col(Col.bookings);

  /// Live list, newest request first.
  Stream<List<AdminBooking>> watchAll() => _c.snapshots().map(
        (s) => s.docs.map(AdminBooking.fromDoc).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  Future<void> setStatus(String id, BStatus s) => _c.doc(id).update({'status': s.name});
}

// -----------------------------------------------------------------------------
class CustomerRepository extends Repository {
  CustomerRepository(super.db);

  Stream<List<Customer>> watchAll() => col(Col.users).snapshots().map(
        (s) => s.docs.map(Customer.fromDoc).toList()..sort((a, b) => b.joined.compareTo(a.joined)),
      );
}

// -----------------------------------------------------------------------------
class NotificationRepository extends Repository {
  NotificationRepository(super.db);

  /// Tells the customer (in the customer app) what happened to his booking.
  Future<void> notifyBooking(AdminBooking b, BStatus s) {
    final confirmed = s == BStatus.confirmed;
    return col(Col.notifications).add({
      'userEmail': b.userEmail,
      'type': confirmed ? 'booking_confirmed' : 'booking_cancelled',
      'title': confirmed ? 'Visit confirmed' : 'Visit cancelled',
      'body': 'Your visit to ${b.property} on ${fmtDate(b.date)} at ${b.time} was '
          '${confirmed ? 'confirmed' : 'cancelled'} by our agent.',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

// -----------------------------------------------------------------------------
class FirestoreService {
  FirestoreService(FirebaseFirestore db)
      : admins = AdminAccountRepository(db),
        properties = PropertyRepository(db),
        bookings = BookingRepository(db),
        customers = CustomerRepository(db),
        notifications = NotificationRepository(db);

  final AdminAccountRepository admins;
  final PropertyRepository properties;
  final BookingRepository bookings;
  final CustomerRepository customers;
  final NotificationRepository notifications;
}

// -----------------------------------------------------------------------------
class CloudinaryException implements Exception {
  CloudinaryException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Uploads an image to Cloudinary (unsigned preset) and returns its https URL.
class CloudinaryService {
  Future<String> uploadImage(Uint8List bytes, {String filename = 'photo.jpg'}) async {
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$kCloudinaryCloudName/image/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = kCloudinaryUploadPreset
      ..fields['folder'] = kCloudinaryFolder
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final response = await http.Response.fromStream(await request.send());
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      final err = body['error'];
      throw CloudinaryException(err is Map ? '${err['message']}' : 'Upload failed (${response.statusCode})');
    }
    return body['secure_url'] as String;
  }
}
