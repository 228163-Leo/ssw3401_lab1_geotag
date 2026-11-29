/// Immutable model representing a captured photo tagged with GPS coordinates
/// and cached locally via SharedPreferences before cloud synchronization.
class GeoPhotoRecord {
  const GeoPhotoRecord({
    required this.imagePath,
    required this.capturedAt,
    required this.locationStatus,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.altitude,
    this.isSyncedToCloud = false,
  });

  final String imagePath;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? altitude;
  final DateTime capturedAt;
  final String locationStatus;
  final bool isSyncedToCloud;

  bool get hasCoordinates => latitude != null && longitude != null;

  String get formattedLatitude =>
      latitude != null ? latitude!.toStringAsFixed(6) : 'Unavailable';

  String get formattedLongitude =>
      longitude != null ? longitude!.toStringAsFixed(6) : 'Unavailable';

  String get formattedAccuracy =>
      accuracy != null ? '± ${accuracy!.toStringAsFixed(1)} m' : 'Unavailable';

  String get formattedAltitude =>
      altitude != null ? '${altitude!.toStringAsFixed(1)} m' : 'Unavailable';

  String get formattedTimestamp {
    final local = capturedAt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    final s = local.second.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min:$s';
  }
}
