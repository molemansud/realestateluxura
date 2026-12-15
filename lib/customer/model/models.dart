
//Salwa's Note :  models.dart – the data classes of the customer app.
//  Every class knows how to read itself from a Firestore document
//  (fromDoc) and how to turn itself into a Firestore map (toMap).
//  The field names below are the SHARED schema – the admin app uses the same.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/core.dart';

//_time is a function if recived dynamic value is a Timestamp, it converts it to DateTime, otherwise returns current DateTime
DateTime _time(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

// -----------------------------------------------------------------------------
// Property            collection: properties
// -----------------------------------------------------------------------------
class Property {
  const Property({
    required this.id,
    required this.status,
    required this.image,
    required this.video,
    required this.location,
    required this.title,
    required this.beds,
    required this.baths,
    required this.area,
    required this.priceValue,
    required this.about,
    required this.createdAt,
  });

  final String id;

  /// Listing type shown to customers: "For Sale" / "For Rent" / "For Investment".
  final String status;

  /// Cloudinary URL of the photo (an asset file name also works).
  final String image;

  /// Optional video: a full URL, or a file name inside assets/Videos/.
  final String video;
  final String location, title, about;
  final int beds, baths, area, priceValue;
  final DateTime createdAt;

  String get price => money(priceValue);

  String get specs => [
        if (beds > 0) '$beds Bed',
        if (baths > 0) '$baths Bath',
        if (area > 0) '${commas(area)} sqft',
      ].join(' • ');

  List<String> get specList => specs.isEmpty ? const [] : specs.split(' • ');

  String get description => about.trim().isNotEmpty
      ? about.trim()
      : 'A refined ${status.toLowerCase()} opportunity in $location. $title combines timeless architecture with modern comfort, premium finishes and exceptional privacy, designed for people who expect more from their home.';

  factory Property.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Property(
      id: d.id,
      status: m['listingType'] as String? ?? 'For Sale',
      image: m['image'] as String? ?? '',
      video: m['video'] as String? ?? '',
      location: m['location'] as String? ?? '',
      title: m['name'] as String? ?? '',
      beds: (m['beds'] as num?)?.toInt() ?? 0,
      baths: (m['baths'] as num?)?.toInt() ?? 0,
      area: (m['area'] as num?)?.toInt() ?? 0,
      priceValue: (m['price'] as num?)?.toInt() ?? 0,
      about: m['description'] as String? ?? '',
      createdAt: _time(m['createdAt']),
    );
  }
}
// this is a helper function for choosing an Icon .

IconData specIcon(String s) {
  final l = s.toLowerCase();
  if (l.contains('bed')) return Icons.bed_outlined;
  if (l.contains('bath')) return Icons.bathtub_outlined;
  return Icons.square_foot;
}

// -----------------------------------------------------------------------------
// Booking status
// -----------------------------------------------------------------------------
enum BookingStatus { pending, confirmed, cancelled }

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.pending => 'Pending',
        BookingStatus.confirmed => 'Confirmed',
        BookingStatus.cancelled => 'Cancelled',
      };
  Color get color => switch (this) {
        BookingStatus.pending => const Color(0xFFD97706),
        BookingStatus.confirmed => const Color(0xFF16A34A),
        BookingStatus.cancelled => const Color(0xFFDC2626),
      };
  IconData get icon => switch (this) {
        BookingStatus.pending => Icons.schedule,
        BookingStatus.confirmed => Icons.check_circle_outline,
        BookingStatus.cancelled => Icons.cancel_outlined,
      };
}

// -----------------------------------------------------------------------------
// UserAccount         collection: users
// -----------------------------------------------------------------------------
class UserAccount {
  UserAccount({
    required this.id,
    required this.email,
    required this.name,
    required this.phone,
    required this.passHash,
    required this.salt,
    this.avatar = -1,
    this.notifications = true,
  });

  final String id;
  String email, name, phone;
  final String passHash, salt;

  /// -1 = show initials no avatar , 0..3 = use a1.jpg … a4.jpg as profile photo
  int avatar;
  bool notifications;

  String get firstName => name.trim().split(' ').first;
  // salwa mansur ---> return SM 
  String get initials => name
      .trim()
      .split(' ')
      .where((e) => e.isNotEmpty)
      .take(2)
      .map((e) => e[0].toUpperCase())
      .join();

  UserAccount withId(String newId) => UserAccount(
        id: newId,
        email: email,
        name: name,
        phone: phone,
        passHash: passHash,
        salt: salt,
        avatar: avatar,
        notifications: notifications,
      );

  Map<String, dynamic> toMap() => {
        'email': email,
        'name': name,
        'phone': phone,
        'passHash': passHash,
        'salt': salt,
        'avatar': avatar,
        'notifications': notifications,
      };

  factory UserAccount.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return UserAccount(
      id: d.id,
      email: m['email'] as String? ?? '',
      name: m['name'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      passHash: m['passHash'] as String? ?? '',
      salt: m['salt'] as String? ?? '',
      avatar: (m['avatar'] as num?)?.toInt() ?? -1,
      notifications: m['notifications'] as bool? ?? true,
    );
  }
}

// -----------------------------------------------------------------------------
// Booking             collection: bookings
// -----------------------------------------------------------------------------
class Booking {
  Booking({
    required this.id,
    required this.userEmail,
    required this.customerName,
    required this.phone,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyImage,
    required this.date,
    required this.time,
    this.note = '',
    this.status = BookingStatus.pending,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String userEmail, customerName, phone;

  /// The property is copied into the booking (title + image) so the booking
  /// still reads correctly if the property is later edited or removed.
  final String propertyId, propertyTitle, propertyImage;
  final DateTime date;
  final String time, note;
  BookingStatus status;
  final DateTime createdAt;

  Booking withId(String newId) => Booking(
        id: newId,
        userEmail: userEmail,
        customerName: customerName,
        phone: phone,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        propertyImage: propertyImage,
        date: date,
        time: time,
        note: note,
        status: status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'userEmail': userEmail,
        'customerName': customerName,
        'phone': phone,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'propertyImage': propertyImage,
        'date': Timestamp.fromDate(date),
        'time': time,
        'note': note,
        'status': status.name,
      };

  factory Booking.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Booking(
      id: d.id,
      userEmail: m['userEmail'] as String? ?? '',
      customerName: m['customerName'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      propertyId: m['propertyId'] as String? ?? '',
      propertyTitle: m['propertyTitle'] as String? ?? '',
      propertyImage: m['propertyImage'] as String? ?? '',
      date: _time(m['date']),
      time: m['time'] as String? ?? kVisitTimes.first,
      note: m['note'] as String? ?? '',
      status: BookingStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => BookingStatus.pending,
      ),
      createdAt: _time(m['createdAt']),
    );
  }
}

// -----------------------------------------------------------------------------
// AppNotification     collection: notifications (written by the admin app)
// -----------------------------------------------------------------------------
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
  });

  final String id, type, title, body;
  final DateTime createdAt;
  final bool read;

  IconData get icon => switch (type) {
        'booking_confirmed' => Icons.check_circle_outline,
        'booking_cancelled' => Icons.cancel_outlined,
        _ => Icons.notifications_none,
      };

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AppNotification(
      id: d.id,
      type: m['type'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      createdAt: _time(m['createdAt']),
      read: m['read'] as bool? ?? false,
    );
  }
}
