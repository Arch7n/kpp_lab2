import 'carrier.dart';
import 'parcel_attachment.dart';
import 'parcel_status.dart';
import 'tracking_event.dart';

/// Comprehensive parcel model supporting Cloud Firestore sync,
/// attachments, tracking history timeline and local serialization.
class Parcel {
  const Parcel({
    this.id,
    this.userId,
    required this.title,
    required this.trackingNumber,
    required this.carrier,
    required this.status,
    required this.updatedAt,
    this.shop,
    this.isArchived = false,
    this.branchTitle,
    this.branchAddress,
    this.storageNote,
    this.weightKg,
    this.costUah,
    this.createdAt,
    this.events = const [],
    this.attachments = const [],
  });

  /// Firestore document ID or unique identifier
  final String? id;

  /// Firebase Auth UID of the owner
  final String? userId;

  final String title;
  final String trackingNumber;
  final Carrier carrier;
  final ParcelStatus status;

  /// Human readable time of the last status change, e.g. "Сьогодні, 09:12"
  final String updatedAt;
  final String? shop;
  final bool isArchived;
  final String? branchTitle;
  final String? branchAddress;
  final String? storageNote;

  final double? weightKg;
  final double? costUah;
  final DateTime? createdAt;

  /// Timeline checkpoint events
  final List<TrackingEvent> events;

  /// Files & media attached to this parcel
  final List<ParcelAttachment> attachments;

  Parcel copyWith({
    String? id,
    String? userId,
    String? title,
    String? trackingNumber,
    Carrier? carrier,
    ParcelStatus? status,
    String? updatedAt,
    String? shop,
    bool? isArchived,
    String? branchTitle,
    String? branchAddress,
    String? storageNote,
    double? weightKg,
    double? costUah,
    DateTime? createdAt,
    List<TrackingEvent>? events,
    List<ParcelAttachment>? attachments,
  }) {
    return Parcel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      carrier: carrier ?? this.carrier,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      shop: shop ?? this.shop,
      isArchived: isArchived ?? this.isArchived,
      branchTitle: branchTitle ?? this.branchTitle,
      branchAddress: branchAddress ?? this.branchAddress,
      storageNote: storageNote ?? this.storageNote,
      weightKg: weightKg ?? this.weightKg,
      costUah: costUah ?? this.costUah,
      createdAt: createdAt ?? this.createdAt,
      events: events ?? this.events,
      attachments: attachments ?? this.attachments,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'trackingNumber': trackingNumber,
      'carrier': carrier.name,
      'status': status.name,
      'updatedAt': updatedAt,
      'shop': shop,
      'isArchived': isArchived,
      'branchTitle': branchTitle,
      'branchAddress': branchAddress,
      'storageNote': storageNote,
      'weightKg': weightKg,
      'costUah': costUah,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'events': events.map((e) => e.toMap()).toList(),
      'attachments': attachments.map((a) => a.toFirestore()).toList(),
    };
  }

  factory Parcel.fromFirestore(Map<String, dynamic> data, [String? docId]) {
    final rawEvents = data['events'] as List<dynamic>?;
    final eventsList = rawEvents != null
        ? rawEvents
            .map((e) => TrackingEvent.fromMap(e as Map<String, dynamic>))
            .toList()
        : <TrackingEvent>[];

    final rawAttachments = data['attachments'] as List<dynamic>?;
    final attachmentsList = rawAttachments != null
        ? rawAttachments
            .map((a) => ParcelAttachment.fromFirestore(a as Map<String, dynamic>))
            .toList()
        : <ParcelAttachment>[];

    return Parcel(
      id: docId ?? data['id'] as String?,
      userId: data['userId'] as String?,
      title: data['title'] as String? ?? '',
      trackingNumber: data['trackingNumber'] as String? ?? '',
      carrier: Carrier.values.firstWhere(
        (c) => c.name == data['carrier'],
        orElse: () => Carrier.novaPoshta,
      ),
      status: ParcelStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => ParcelStatus.inTransit,
      ),
      updatedAt: data['updatedAt'] as String? ?? '',
      shop: data['shop'] as String?,
      isArchived: data['isArchived'] as bool? ?? false,
      branchTitle: data['branchTitle'] as String?,
      branchAddress: data['branchAddress'] as String?,
      storageNote: data['storageNote'] as String?,
      weightKg: (data['weightKg'] as num?)?.toDouble(),
      costUah: (data['costUah'] as num?)?.toDouble(),
      createdAt: data['createdAt'] != null
          ? DateTime.tryParse(data['createdAt'] as String)
          : null,
      events: eventsList,
      attachments: attachmentsList,
    );
  }

  Map<String, dynamic> toJson() => toFirestore();

  factory Parcel.fromJson(Map<String, dynamic> json) =>
      Parcel.fromFirestore(json, json['id'] as String?);
}
