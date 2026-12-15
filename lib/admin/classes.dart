// =============================================================================
//  models.dart – the data classes of the admin app.
//
//  fromDoc / toMap use the SHARED Firestore schema (same as the customer app).
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../admin/brain.dart';

DateTime _time(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

// ---- statuses ---------------------------------------------------------------

enum PStatus { active, pending, sold, draft }

extension PStatusX on PStatus {
  String get label => switch (this) { PStatus.active => 'Active', PStatus.pending => 'Pending', PStatus.sold => 'Sold', PStatus.draft => 'Draft' };
  Color get color => switch (this) { PStatus.active => kGreen, PStatus.pending => kAmber, PStatus.sold => kBlue, PStatus.draft => kMuted };
}

enum BStatus { pending, confirmed, cancelled }

extension BStatusX on BStatus {
  String get label => switch (this) { BStatus.pending => 'Pending', BStatus.confirmed => 'Confirmed', BStatus.cancelled => 'Cancelled' };
  Color get color => switch (this) { BStatus.pending => kAmber, BStatus.confirmed => kGreen, BStatus.cancelled => kRed };
}

/// What customers see on a listing (separate from the admin status above).
const List<String> kListingTypes = ['For Sale', 'For Rent', 'For Investment'];

// ---- AdminAccount            collection: admins ------------------------------

class AdminAccount {
  AdminAccount({
    required this.id,
    required this.username,
    required this.passHash,
    required this.salt,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.avatar = -1,
    this.notifications = true,
    this.emailAlerts = true,
    this.darkMode = false,
    this.language = 'English',
  });

  final String id, username, passHash, salt, role;
  String name, email, phone, language;
  int avatar;
  bool notifications, emailAlerts, darkMode;

  factory AdminAccount.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AdminAccount(
      id: d.id,
      username: m['username'] as String? ?? '',
      passHash: m['passHash'] as String? ?? '',
      salt: m['salt'] as String? ?? '',
      name: m['name'] as String? ?? '',
      email: m['email'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      role: m['role'] as String? ?? 'Administrator',
      avatar: (m['avatar'] as num?)?.toInt() ?? -1,
      notifications: m['notifications'] as bool? ?? true,
      emailAlerts: m['emailAlerts'] as bool? ?? true,
      darkMode: m['darkMode'] as bool? ?? false,
      language: m['language'] as String? ?? 'English',
    );
  }
}

// ---- AdminProperty           collection: properties --------------------------

class AdminProperty {
  AdminProperty({
    required this.id,
    required this.name,
    required this.location,
    required this.price,
    required this.status,
    required this.image,
    this.listingType = 'For Sale',
    this.video = '',
    this.beds = 3,
    this.baths = 2,
    this.area = 2000,
    this.description = '',
    DateTime? createdAt,
    this.soldAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Empty for a property that was not saved yet.
  final String id;
  String name, location, image, video, description, listingType;
  int price, beds, baths, area;
  PStatus status;
  final DateTime createdAt;
  DateTime? soldAt;

  Map<String, dynamic> toMap() => {
        'name': name,
        'location': location,
        'price': price,
        'status': status.name,
        'listingType': listingType,
        'image': image, // Cloudinary URL
        'video': video,
        'beds': beds,
        'baths': baths,
        'area': area,
        'description': description,
        'soldAt': soldAt == null ? null : Timestamp.fromDate(soldAt!),
      };

  factory AdminProperty.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AdminProperty(
      id: d.id,
      name: m['name'] as String? ?? '',
      location: m['location'] as String? ?? '',
      price: (m['price'] as num?)?.toInt() ?? 0,
      status: PStatus.values.firstWhere((s) => s.name == m['status'], orElse: () => PStatus.draft),
      image: m['image'] as String? ?? '',
      listingType: m['listingType'] as String? ?? 'For Sale',
      video: m['video'] as String? ?? '',
      beds: (m['beds'] as num?)?.toInt() ?? 0,
      baths: (m['baths'] as num?)?.toInt() ?? 0,
      area: (m['area'] as num?)?.toInt() ?? 0,
      description: m['description'] as String? ?? '',
      createdAt: _time(m['createdAt']),
      soldAt: m['soldAt'] is Timestamp ? (m['soldAt'] as Timestamp).toDate() : null,
    );
  }
}

// ---- AdminBooking            collection: bookings ----------------------------

class AdminBooking {
  AdminBooking(this.id, this.customer, this.property, this.date, this.time, this.phone, this.status,
      {this.userEmail = '', this.propertyId = '', this.note = '', DateTime? createdAt})
      : createdAt = createdAt ?? DateTime.now();

  final String id, customer, property, time, phone, userEmail, propertyId, note;
  final DateTime date, createdAt;
  BStatus status;

  factory AdminBooking.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AdminBooking(
      d.id,
      m['customerName'] as String? ?? '',
      m['propertyTitle'] as String? ?? '',
      _time(m['date']),
      m['time'] as String? ?? '',
      m['phone'] as String? ?? '',
      BStatus.values.firstWhere((s) => s.name == m['status'], orElse: () => BStatus.pending),
      userEmail: m['userEmail'] as String? ?? '',
      propertyId: m['propertyId'] as String? ?? '',
      note: m['note'] as String? ?? '',
      createdAt: _time(m['createdAt']),
    );
  }
}

// ---- Customer                collection: users (created by the customer app) --

class Customer {
  Customer(this.id, this.name, this.email, this.phone, this.joined, this.avatar, {this.active = true});
  final String id, name, email, phone;
  final DateTime joined;
  final int avatar;
  final bool active;

  factory Customer.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Customer(
      d.id,
      m['name'] as String? ?? '',
      m['email'] as String? ?? '',
      m['phone'] as String? ?? '',
      _time(m['createdAt']),
      (m['avatar'] as num?)?.toInt() ?? -1,
      active: m['active'] as bool? ?? true,
    );
  }
}
