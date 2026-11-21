import 'parcel_status.dart';

/// Single checkpoint event in the parcel's delivery timeline
class TrackingEvent {
  const TrackingEvent({
    required this.id,
    required this.status,
    required this.title,
    required this.description,
    required this.location,
    required this.timestamp,
    this.dateLabel,
  });

  final String id;
  final ParcelStatus status;
  final String title;
  final String description;
  final String location;
  final DateTime timestamp;

  /// Optional display label e.g. "29.09, 09:12"
  final String? dateLabel;

  String get formattedDate {
    if (dateLabel != null && dateLabel!.isNotEmpty) return dateLabel!;
    final d = timestamp;
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final hour = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$day.$month, $hour:$min';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'status': status.name,
      'title': title,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'dateLabel': dateLabel,
    };
  }

  factory TrackingEvent.fromMap(Map<String, dynamic> map, [String? id]) {
    return TrackingEvent(
      id: id ?? (map['id'] as String? ?? ''),
      status: ParcelStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => ParcelStatus.inTransit,
      ),
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      location: map['location'] as String? ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      dateLabel: map['dateLabel'] as String?,
    );
  }
}
