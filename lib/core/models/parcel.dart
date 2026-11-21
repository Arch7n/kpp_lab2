import 'carrier.dart';
import 'parcel_status.dart';

/// Immutable parcel model with serialization and copyWith support
class Parcel {
  const Parcel({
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
  });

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

  Parcel copyWith({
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
  }) {
    return Parcel(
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
    };
  }

  factory Parcel.fromJson(Map<String, dynamic> json) {
    return Parcel(
      title: json['title'] as String? ?? '',
      trackingNumber: json['trackingNumber'] as String? ?? '',
      carrier: Carrier.values.firstWhere(
        (c) => c.name == json['carrier'],
        orElse: () => Carrier.novaPoshta,
      ),
      status: ParcelStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => ParcelStatus.inTransit,
      ),
      updatedAt: json['updatedAt'] as String? ?? '',
      shop: json['shop'] as String?,
      isArchived: json['isArchived'] as bool? ?? false,
      branchTitle: json['branchTitle'] as String?,
      branchAddress: json['branchAddress'] as String?,
      storageNote: json['storageNote'] as String?,
    );
  }
}
