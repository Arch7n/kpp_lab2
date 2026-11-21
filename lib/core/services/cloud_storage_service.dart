import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../models/parcel_attachment.dart';

/// Service responsible for file uploading and downloading via Firebase Cloud Storage
class CloudStorageService {
  CloudStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  /// Uploads user avatar image to Firebase Storage: `users/{userId}/avatar.jpg`
  Future<String> uploadAvatar({
    required String userId,
    required File file,
  }) async {
    try {
      final ref = _storage.ref().child('users/$userId/avatar.jpg');
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'userId': userId},
      );
      final uploadTask = await ref.putFile(file, metadata);
      final url = await uploadTask.ref.getDownloadURL();
      return url;
    } catch (e) {
      debugPrint('CloudStorage uploadAvatar error: $e');
      rethrow;
    }
  }

  /// Uploads an attachment (photo, receipt, invoice) for a parcel:
  /// `users/{userId}/parcels/{parcelId}/attachments/{fileName}`
  Future<ParcelAttachment> uploadParcelAttachment({
    required String userId,
    required String parcelId,
    required File file,
    required String fileName,
  }) async {
    try {
      final ext = fileName.split('.').last.toLowerCase();
      String contentType = 'application/octet-stream';
      String fileType = 'file';

      if (['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        contentType = 'image/$ext';
        fileType = 'image';
      } else if (ext == 'pdf') {
        contentType = 'application/pdf';
        fileType = 'pdf';
      }

      final storagePath = 'users/$userId/parcels/$parcelId/attachments/$fileName';
      final ref = _storage.ref().child(storagePath);
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'userId': userId,
          'parcelId': parcelId,
          'originalName': fileName,
        },
      );

      final uploadTask = await ref.putFile(file, metadata);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      final size = await file.length();

      return ParcelAttachment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        parcelId: parcelId,
        userId: userId,
        fileName: fileName,
        fileUrl: downloadUrl,
        storagePath: storagePath,
        fileSizeBytes: size,
        fileType: fileType,
        uploadedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('CloudStorage uploadParcelAttachment error: $e');
      rethrow;
    }
  }

  /// Deletes a file from Firebase Cloud Storage by its path
  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      final ref = _storage.ref().child(storagePath);
      await ref.delete();
    } catch (e) {
      debugPrint('CloudStorage deleteFile error: $e');
    }
  }
}
