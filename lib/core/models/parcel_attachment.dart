/// Model representing a file or media attached to a parcel in Cloud Storage
class ParcelAttachment {
  const ParcelAttachment({
    required this.id,
    required this.parcelId,
    required this.userId,
    required this.fileName,
    required this.fileUrl,
    required this.storagePath,
    required this.fileSizeBytes,
    required this.fileType,
    required this.uploadedAt,
  });

  final String id;
  final String parcelId;
  final String userId;
  final String fileName;
  final String fileUrl;
  final String storagePath;
  final int fileSizeBytes;

  /// 'image', 'pdf', or 'file'
  final String fileType;
  final DateTime uploadedAt;

  bool get isImage =>
      fileType == 'image' ||
      fileName.toLowerCase().endsWith('.jpg') ||
      fileName.toLowerCase().endsWith('.jpeg') ||
      fileName.toLowerCase().endsWith('.png') ||
      fileName.toLowerCase().endsWith('.webp');

  bool get isPdf =>
      fileType == 'pdf' || fileName.toLowerCase().endsWith('.pdf');

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'parcelId': parcelId,
      'userId': userId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'fileSizeBytes': fileSizeBytes,
      'fileType': fileType,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  factory ParcelAttachment.fromFirestore(Map<String, dynamic> data, [String? docId]) {
    return ParcelAttachment(
      id: docId ?? (data['id'] as String? ?? ''),
      parcelId: data['parcelId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      fileName: data['fileName'] as String? ?? 'file',
      fileUrl: data['fileUrl'] as String? ?? '',
      storagePath: data['storagePath'] as String? ?? '',
      fileSizeBytes: (data['fileSizeBytes'] as num?)?.toInt() ?? 0,
      fileType: data['fileType'] as String? ?? 'file',
      uploadedAt: data['uploadedAt'] != null
          ? DateTime.tryParse(data['uploadedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  ParcelAttachment copyWith({
    String? id,
    String? parcelId,
    String? userId,
    String? fileName,
    String? fileUrl,
    String? storagePath,
    int? fileSizeBytes,
    String? fileType,
    DateTime? uploadedAt,
  }) {
    return ParcelAttachment(
      id: id ?? this.id,
      parcelId: parcelId ?? this.parcelId,
      userId: userId ?? this.userId,
      fileName: fileName ?? this.fileName,
      fileUrl: fileUrl ?? this.fileUrl,
      storagePath: storagePath ?? this.storagePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileType: fileType ?? this.fileType,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }
}
