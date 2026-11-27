import 'dart:convert';

import 'package:equatable/equatable.dart';

/// One GPS reading: what `Geolocator.getCurrentPosition()` returned.
class GeoFix extends Equatable {
  const GeoFix({
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;

  /// Meters above sea level.
  final double altitude;

  /// Radius of uncertainty in meters (the "± 12.4 m").
  final double accuracy;
  final DateTime timestamp;

  /// e.g. `43.2389° N, 76.8897° E`
  String get shortLabel =>
      '${latitude.abs().toStringAsFixed(4)}° ${latitude >= 0 ? 'N' : 'S'}, '
      '${longitude.abs().toStringAsFixed(4)}° ${longitude >= 0 ? 'E' : 'W'}';

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'accuracy': accuracy,
    'timestamp': timestamp.toIso8601String(),
  };

  factory GeoFix.fromJson(Map<String, dynamic> json) => GeoFix(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    altitude: (json['altitude'] as num?)?.toDouble() ?? 0,
    accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime(0),
  );

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    altitude,
    accuracy,
    timestamp,
  ];
}

/// One saved page of the Geotagged Photo Diary. Only metadata is stored in
/// SharedPreferences; the photo itself stays a file on disk at [photoPath].
class DiaryEntry extends Equatable {
  const DiaryEntry({
    required this.id,
    required this.photoPath,
    required this.caption,
    required this.createdAt,
    this.location,
  });

  final String id;
  final String photoPath;
  final String caption;
  final DateTime createdAt;

  /// Null when the user saved without a GPS fix (e.g. permission denied).
  final GeoFix? location;

  Map<String, dynamic> toJson() => {
    'id': id,
    'photoPath': photoPath,
    'caption': caption,
    'createdAt': createdAt.toIso8601String(),
    'location': location?.toJson(),
  };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as String,
    photoPath: json['photoPath'] as String,
    caption: json['caption'] as String? ?? '',
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime(0),
    location: json['location'] is Map<String, dynamic>
        ? GeoFix.fromJson(json['location'] as Map<String, dynamic>)
        : null,
  );

  static String encodeList(List<DiaryEntry> entries) =>
      jsonEncode(entries.map((e) => e.toJson()).toList());

  /// Returns an empty list if nothing was saved or the data is corrupt.
  static List<DiaryEntry> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  @override
  List<Object?> get props => [id, photoPath, caption, createdAt, location];
}

/// e.g. `2026-11-24 14:30:15`
String formatTimestamp(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}
