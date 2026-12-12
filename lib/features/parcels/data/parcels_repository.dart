import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/models/parcel.dart';
import '../../../core/models/parcel_attachment.dart';
import '../../../core/models/tracking_event.dart';

/// Abstract contract for parcels data access
abstract class ParcelsRepository {
  Stream<List<Parcel>> watchParcels({required String userId});
  Future<List<Parcel>> getParcels({required String userId});
  Future<String> addParcel(Parcel parcel);
  Future<void> updateParcel(Parcel parcel);
  Future<void> deleteParcel(String parcelId);
  Future<void> toggleArchive(String parcelId, bool isArchived);
  Future<void> addEvent(String parcelId, TrackingEvent event);
  Future<void> addAttachment(String parcelId, ParcelAttachment attachment);
  Future<void> removeAttachment(String parcelId, String attachmentId);
}

/// Production implementation using Cloud Firestore with offline cache enabled
class FirestoreParcelsRepository implements ParcelsRepository {
  FirestoreParcelsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _parcelsCol =>
      _firestore.collection('parcels');

  @override
  Stream<List<Parcel>> watchParcels({required String userId}) {
    return _parcelsCol
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Parcel.fromFirestore(doc.data(), doc.id);
      }).toList();
    });
  }

  @override
  Future<List<Parcel>> getParcels({required String userId}) async {
    try {
      final snapshot = await _parcelsCol
          .where('userId', isEqualTo: userId)
          .get(const GetOptions(source: Source.serverAndCache));

      return snapshot.docs.map((doc) {
        return Parcel.fromFirestore(doc.data(), doc.id);
      }).toList();
    } catch (e) {
      debugPrint('Firestore getParcels error: $e');
      return [];
    }
  }

  @override
  Future<String> addParcel(Parcel parcel) async {
    final docRef = parcel.id != null && parcel.id!.isNotEmpty
        ? _parcelsCol.doc(parcel.id)
        : _parcelsCol.doc();

    final data = parcel.toFirestore()..['id'] = docRef.id;
    await docRef.set(data, SetOptions(merge: true));
    return docRef.id;
  }

  @override
  Future<void> updateParcel(Parcel parcel) async {
    if (parcel.id == null || parcel.id!.isEmpty) return;
    await _parcelsCol.doc(parcel.id).set(
          parcel.toFirestore(),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> deleteParcel(String parcelId) async {
    if (parcelId.isEmpty) return;
    await _parcelsCol.doc(parcelId).delete();
  }

  @override
  Future<void> toggleArchive(String parcelId, bool isArchived) async {
    if (parcelId.isEmpty) return;
    await _parcelsCol.doc(parcelId).update({
      'isArchived': isArchived,
      'updatedAt': 'Оновлено щойно',
    });
  }

  @override
  Future<void> addEvent(String parcelId, TrackingEvent event) async {
    if (parcelId.isEmpty) return;
    await _parcelsCol.doc(parcelId).update({
      'events': FieldValue.arrayUnion([event.toMap()]),
      'status': event.status.name,
      'updatedAt': event.formattedDate,
    });
  }

  @override
  Future<void> addAttachment(String parcelId, ParcelAttachment attachment) async {
    if (parcelId.isEmpty) return;
    await _parcelsCol.doc(parcelId).update({
      'attachments': FieldValue.arrayUnion([attachment.toFirestore()]),
    });
  }

  @override
  Future<void> removeAttachment(String parcelId, String attachmentId) async {
    if (parcelId.isEmpty) return;
    final doc = await _parcelsCol.doc(parcelId).get();
    if (!doc.exists) return;
    final parcel = Parcel.fromFirestore(doc.data()!, doc.id);
    final updated = parcel.attachments.where((a) => a.id != attachmentId).toList();
    await _parcelsCol.doc(parcelId).update({
      'attachments': updated.map((a) => a.toFirestore()).toList(),
    });
  }
}
