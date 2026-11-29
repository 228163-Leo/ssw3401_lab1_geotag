import 'dart:io';

import 'package:camera/camera.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/geo_photo_record.dart';

/// Persists captured photo files and caches their paths + GPS metadata locally
/// using SharedPreferences so data survives offline usage and full app restarts.
class LocalCacheService {
  static const String _keyImagePath = 'cached_last_image_path';
  static const String _keyLatitude = 'cached_last_latitude';
  static const String _keyLongitude = 'cached_last_longitude';
  static const String _keyAccuracy = 'cached_last_accuracy';
  static const String _keyAltitude = 'cached_last_altitude';
  static const String _keyCapturedAt = 'cached_last_captured_at';
  static const String _keyLocationStatus = 'cached_last_location_status';
  static const String _keySyncedToCloud = 'cached_last_synced_to_cloud';

  /// Copies a temporary XFile from the camera into the app's persistent
  /// documents directory so the image file is not evicted on app restart.
  Future<String> persistPhotoFile(XFile tempPhoto) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(docsDir.path, 'captured_photos'));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final fileName = 'geotag_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final permanentPath = p.join(photosDir.path, fileName);
    await tempPhoto.saveTo(permanentPath);
    return permanentPath;
  }

  /// Saves the latest captured photo path and GPS coordinates to SharedPreferences.
  Future<void> saveRecord(GeoPhotoRecord record) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_keyImagePath, record.imagePath);
    await prefs.setString(_keyCapturedAt, record.capturedAt.toIso8601String());
    await prefs.setString(_keyLocationStatus, record.locationStatus);
    await prefs.setBool(_keySyncedToCloud, record.isSyncedToCloud);

    if (record.latitude != null) {
      await prefs.setDouble(_keyLatitude, record.latitude!);
    } else {
      await prefs.remove(_keyLatitude);
    }

    if (record.longitude != null) {
      await prefs.setDouble(_keyLongitude, record.longitude!);
    } else {
      await prefs.remove(_keyLongitude);
    }

    if (record.accuracy != null) {
      await prefs.setDouble(_keyAccuracy, record.accuracy!);
    } else {
      await prefs.remove(_keyAccuracy);
    }

    if (record.altitude != null) {
      await prefs.setDouble(_keyAltitude, record.altitude!);
    } else {
      await prefs.remove(_keyAltitude);
    }
  }

  /// Loads the last cached photo record from SharedPreferences.
  /// Returns null if no record has been cached yet.
  Future<GeoPhotoRecord?> loadRecord() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString(_keyImagePath);

    if (imagePath == null || imagePath.isEmpty) {
      return null;
    }

    final capturedAtRaw = prefs.getString(_keyCapturedAt);
    final capturedAt = capturedAtRaw != null
        ? DateTime.tryParse(capturedAtRaw) ?? DateTime.now()
        : DateTime.now();

    return GeoPhotoRecord(
      imagePath: imagePath,
      latitude: prefs.getDouble(_keyLatitude),
      longitude: prefs.getDouble(_keyLongitude),
      accuracy: prefs.getDouble(_keyAccuracy),
      altitude: prefs.getDouble(_keyAltitude),
      capturedAt: capturedAt,
      locationStatus:
          prefs.getString(_keyLocationStatus) ?? 'Loaded from local cache',
      isSyncedToCloud: prefs.getBool(_keySyncedToCloud) ?? false,
    );
  }

  /// Clears cached metadata from SharedPreferences.
  Future<void> clearRecord() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_keyImagePath),
      prefs.remove(_keyLatitude),
      prefs.remove(_keyLongitude),
      prefs.remove(_keyAccuracy),
      prefs.remove(_keyAltitude),
      prefs.remove(_keyCapturedAt),
      prefs.remove(_keyLocationStatus),
      prefs.remove(_keySyncedToCloud),
    ]);
  }
}
