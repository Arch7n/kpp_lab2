import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parcel_attachment.dart';

/// Service responsible for file uploading and deleting
/// via Supabase Storage.
class CloudStorageService {
  CloudStorageService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Supabase Storage bucket name.
  static const String _bucketName = 'parcel-files';

  /// Determines file extension.
  String _getExtension(String fileName) {
    final parts = fileName.split('.');
    if (parts.length < 2) return '';
    return parts.last.toLowerCase();
  }

  /// Determines MIME type based on file extension.
  String _getContentType(String extension) {
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }

  /// Uploads user avatar image to Supabase Storage.
  ///
  /// Storage path: users/{userId}/avatar.{extension}
  Future<String> uploadAvatar({
    required String userId,
    required File file,
  }) async {
    try {
      final extension = _getExtension(file.path);
      final safeExtension = extension.isEmpty ? 'jpg' : extension;

      final storagePath = 'users/$userId/avatar.$safeExtension';

      final contentType = _getContentType(safeExtension);

      await _client.storage.from(_bucketName).upload(
        storagePath,
        file,
        fileOptions: FileOptions(
          contentType: contentType,
          upsert: true,
        ),
      );

      final publicUrl = _client.storage
          .from(_bucketName)
          .getPublicUrl(storagePath);

      return publicUrl;
    } catch (e) {
      debugPrint('Supabase uploadAvatar error: $e');
      rethrow;
    }
  }

  /// Uploads an attachment (photo, receipt, invoice)
  /// for a parcel.
  ///
  /// Storage path:
  /// users/{userId}/parcels/{parcelId}/attachments/{fileName}
  Future<ParcelAttachment> uploadParcelAttachment({
    required String userId,
    required String parcelId,
    required File file,
    required String fileName,
  }) async {
    try {
      final extension = _getExtension(fileName);

      String fileType = 'file';

      if (['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        fileType = 'image';
      } else if (extension == 'pdf') {
        fileType = 'pdf';
      }

      // Prevent accidental directory traversal or nested paths.
      final safeFileName = fileName
          .replaceAll(RegExp(r'[/\\]'), '_')
          .trim();

      final storagePath =
          'users/$userId/parcels/$parcelId/attachments/$safeFileName';

      final contentType = _getContentType(extension);

      await _client.storage
          .from(_bucketName)
          .upload(
        storagePath,
        file,
        fileOptions: FileOptions(
          contentType: contentType,
          upsert: true,
        ),
      );

      final downloadUrl = _client.storage
          .from(_bucketName)
          .getPublicUrl(storagePath);

      final size = await file.length();

      return ParcelAttachment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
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
      debugPrint('Supabase uploadParcelAttachment error: $e');
      rethrow;
    }
  }

  /// Deletes a file from Supabase Storage by its path.
  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty) return;

    try {
      await _client.storage
          .from(_bucketName)
          .remove([storagePath]);
    } catch (e) {
      debugPrint('Supabase deleteFile error: $e');
      rethrow;
    }
  }
}
