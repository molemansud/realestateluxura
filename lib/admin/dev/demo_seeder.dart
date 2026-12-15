// =============================================================================
//  demo_seeder.dart – fills Firestore with DEMO data (customers, bookings,
//  notifications) using the app's own schema.
//
//  * Does NOT touch your properties – it reads the ones you already added
//    and attaches the demo bookings to them (title + image are copied).
//  * Every demo document gets  demo: true  and a fixed id (demo_...), so
//      - running it twice never creates duplicates (it overwrites), and
//      - DemoSeeder.clear() removes exactly the demo data and nothing else.
//  * All demo customers log in with the password  demo1234
//    (e.g. email: sara.demo@luxora.com).
//
//  Delete this file (and the button in account_pages.dart) before release.
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../customer/services/firestore_service.dart' show Col, PasswordHasher;

const String kDemoPassword = 'demo1234';

class _Cust {
  const _Cust(this.key, this.name, this.email, this.phone, this.avatar);
  final String key, name, email, phone;
  final int avatar; // -1 = initials, 0..3 = a1..a4.jpg
}

const _customers = <_Cust>[
  _Cust('01', 'Sara Almansouri', 'sara.demo@luxora.com', '+218 91 234 5671', 0),
  _Cust('02', 'Omar Benali', 'omar.demo@luxora.com', '+218 92 345 6782', 1),
  _Cust('03', 'Layla Haddad', 'layla.demo@luxora.com', '+218 91 456 7893', 2),
  _Cust('04', 'Yusuf Karim', 'yusuf.demo@luxora.com', '+218 94 567 8904', -1),
  _Cust('05', 'Nour Elsayed', 'nour.demo@luxora.com', '+218 91 678 9015', 3),
  _Cust('06', 'Khaled Mansur', 'khaled.demo@luxora.com', '+218 92 789 0126', -1),
  _Cust('07', 'Mariam Saleh', 'mariam.demo@luxora.com', '+218 91 890 1237', 1),
  _Cust('08', 'Hassan Farouk', 'hassan.demo@luxora.com', '+218 94 901 2348', -1),
  _Cust('09', 'Amira Zaid', 'amira.demo@luxora.com', '+218 91 012 3459', 0),
  _Cust('10', 'Tariq Naser', 'tariq.demo@luxora.com', '+218 92 123 4560', 2),
  _Cust('11', 'Huda Mostafa', 'huda.demo@luxora.com', '+218 91 234 5018', -1),
  _Cust('12', 'Ziad Rahman', 'ziad.demo@luxora.com', '+218 94 345 6129', 3),
];

class DemoSeeder {
  DemoSeeder(this.db);
  final FirebaseFirestore db;

  static const _perBatch = 400;

  /// Creates all demo data. Returns a short summary for a snackbar.
  Future<String> run() async {
    final props = await _loadProperties();
    if (props.isEmpty) {
      return 'Add at least one ACTIVE property first – bookings need one.';
    }

    final now = DateTime.now();
    final ops = <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[];
    final salt = 'demo-salt'; // fixed so reruns are identical
    final passHash = PasswordHasher.hash(kDemoPassword, salt);

    DocumentReference<Map<String, dynamic>> ref(String col, String id) =>
        db.collection(col).doc(id);

    // ---- customers (collection: users) --------------------------------------
    for (var i = 0; i < _customers.length; i++) {
      final c = _customers[i];
      ops.add((
        ref(Col.users, 'demo_user_${c.key}'),
        {
          'email': c.email,
          'name': c.name,
          'phone': c.phone,
          'passHash': passHash,
          'salt': salt,
          'avatar': c.avatar,
          'notifications': true,
          'active': i != 9, // one deactivated customer to show that state
          'createdAt': Timestamp.fromDate(now.subtract(Duration(days: 60 - i * 4))),
          'demo': true,
        }
      ));
    }

    // ---- bookings (collection: bookings) ------------------------------------
    // (customer index, day offset from today, time index, status, note)
    const plan = <(int, int, int, String, String)>[
      (0, 2, 1, 'pending', 'Coming with my husband.'),
      (1, 3, 3, 'pending', ''),
      (2, 1, 0, 'confirmed', 'Please have the documents ready.'),
      (3, 4, 2, 'confirmed', ''),
      (4, 5, 4, 'cancelled', 'Something came up.'),
      (5, -3, 5, 'confirmed', ''),
      (6, 6, 1, 'pending', 'Interested in renting for 1 year.'),
      (7, -6, 2, 'cancelled', ''),
      (8, 7, 3, 'confirmed', 'First visit.'),
      (9, -1, 0, 'pending', ''),
      (10, 2, 4, 'pending', 'Can we see the roof terrace?'),
      (11, -10, 1, 'confirmed', ''),
      (0, -14, 2, 'confirmed', 'Second viewing.'),
      (2, 9, 5, 'pending', ''),
      (5, 8, 0, 'pending', 'With my architect.'),
      (3, -20, 3, 'cancelled', ''),
    ];
    const times = ['09:00 AM', '10:30 AM', '12:00 PM', '02:00 PM', '03:30 PM', '05:00 PM'];
    final notifs = <Map<String, dynamic>>[];
    for (var i = 0; i < plan.length; i++) {
      final (ci, dayOff, ti, status, note) = plan[i];
      final c = _customers[ci];
      final p = props[i % props.length];
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: dayOff));
      final created = now.subtract(Duration(days: (dayOff.abs() + 2), hours: i));
      ops.add((
        ref(Col.bookings, 'demo_booking_${i.toString().padLeft(2, '0')}'),
        {
          'userEmail': c.email,
          'customerName': c.name,
          'phone': c.phone,
          'propertyId': p.id,
          'propertyTitle': p.title,
          'propertyImage': p.image,
          'date': Timestamp.fromDate(day),
          'time': times[ti],
          'note': note,
          'status': status,
          'createdAt': Timestamp.fromDate(created),
          'demo': true,
        }
      ));
      if (status != 'pending') {
        final ok = status == 'confirmed';
        notifs.add({
          'userEmail': c.email,
          'type': ok ? 'booking_confirmed' : 'booking_cancelled',
          'title': ok ? 'Visit confirmed' : 'Visit cancelled',
          'body': 'Your visit to ${p.title} at ${times[ti]} was '
              '${ok ? 'confirmed' : 'cancelled'} by our agent.',
          'read': i.isEven,
          'createdAt': Timestamp.fromDate(created.add(const Duration(hours: 3))),
          'demo': true,
        });
      }
    }
    for (var i = 0; i < notifs.length; i++) {
      ops.add((ref(Col.notifications, 'demo_notif_${i.toString().padLeft(2, '0')}'), notifs[i]));
    }

    await _commit(ops);
    return 'Demo data added: ${_customers.length} customers, ${plan.length} bookings, '
        '${notifs.length} notifications.';
  }

  /// Removes everything created by [run] (documents with demo == true).
  Future<String> clear() async {
    var total = 0;
    for (final name in [
      Col.users,
      Col.bookings,
      Col.notifications,
      'conversations', // chat documents from older demo runs (feature removed)
      'messages',
    ]) {
      final snap = await db.collection(name).where('demo', isEqualTo: true).get();
      total += snap.docs.length;
      for (var i = 0; i < snap.docs.length; i += _perBatch) {
        final b = db.batch();
        for (final d in snap.docs.skip(i).take(_perBatch)) {
          b.delete(d.reference);
        }
        await b.commit();
      }
    }
    return 'Removed $total demo documents.';
  }

  // ---------------------------------------------------------------------------
  Future<List<({String id, String title, String image})>> _loadProperties() async {
    final snap =
        await db.collection(Col.properties).where('status', isEqualTo: 'active').get();
    return snap.docs
        .map((d) => (
              id: d.id,
              title: d.data()['name'] as String? ?? '',
              image: d.data()['image'] as String? ?? '',
            ))
        .toList();
  }

  Future<void> _commit(
      List<(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)> ops) async {
    for (var i = 0; i < ops.length; i += _perBatch) {
      final b = db.batch();
      for (final (r, data) in ops.skip(i).take(_perBatch)) {
        b.set(r, data); // full overwrite -> rerunning gives identical data
      }
      await b.commit();
    }
  }
}
