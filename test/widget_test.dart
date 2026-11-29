import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ssw3401_lab1_geotag/main.dart';
import 'package:ssw3401_lab1_geotag/models/geo_photo_record.dart';
import 'package:ssw3401_lab1_geotag/services/local_cache_service.dart';
import 'package:ssw3401_lab1_geotag/services/location_service.dart';
import 'package:ssw3401_lab1_geotag/viewmodels/geo_capture_view_model.dart';

class _DeniedLocationService extends LocationService {
  @override
  Future<LocationPermissionResult> handleLocationPermission() async {
    return const LocationPermissionResult(
      state: LocationAccessState.denied,
      message: 'Location permission was denied by user.',
    );
  }

  @override
  Future<LocationFetchResult> getCurrentLocation() async {
    return const LocationFetchResult(
      accessState: LocationAccessState.denied,
      statusMessage: 'Location permission was denied by user.',
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalCacheService (SharedPreferences)', () {
    test('persists and reloads image path and GPS coordinates across restarts',
        () async {
      final service = LocalCacheService();
      final record = GeoPhotoRecord(
        imagePath: '/data/user/0/app/captured_photos/sample.jpg',
        latitude: 3.000123,
        longitude: 101.707456,
        accuracy: 4.5,
        altitude: 42.0,
        capturedAt: DateTime.utc(2026, 11, 29, 10, 30, 0),
        locationStatus: 'GPS Tagged',
        isSyncedToCloud: false,
      );

      await service.saveRecord(record);

      // Simulate a fresh service instance after full app restart
      final reloaded = await LocalCacheService().loadRecord();
      expect(reloaded, isNotNull);
      expect(reloaded!.imagePath, record.imagePath);
      expect(reloaded.latitude, closeTo(3.000123, 0.000001));
      expect(reloaded.longitude, closeTo(101.707456, 0.000001));
      expect(reloaded.accuracy, closeTo(4.5, 0.01));
      expect(reloaded.locationStatus, 'GPS Tagged');
      expect(reloaded.isSyncedToCloud, isFalse);
    });

    test('clears cached values cleanly', () async {
      final service = LocalCacheService();
      await service.saveRecord(
        GeoPhotoRecord(
          imagePath: '/tmp/test.jpg',
          capturedAt: DateTime.now(),
          locationStatus: 'GPS Tagged',
        ),
      );
      await service.clearRecord();
      expect(await service.loadRecord(), isNull);
    });
  });

  group('GeoCaptureViewModel permission denial resilience', () {
    test('handles denied location permission gracefully without crashing',
        () async {
      final vm = GeoCaptureViewModel(
        cacheService: LocalCacheService(),
        locationService: _DeniedLocationService(),
      );

      final result = await vm.fetchCurrentLocation();
      expect(result.position, isNull);
      expect(result.accessState, LocationAccessState.denied);
      expect(vm.needsLocationRecovery, isTrue);
      expect(vm.locationStatusMessage, contains('denied'));

      vm.dispose();
    });
  });

  group('GeoTagApp responsive UI & auto-restore widget tests', () {
    testWidgets('renders cleanly with zero overflow on compact phone screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GeoTagApp(autoInitCamera: false));
      await tester.pumpAndSettle();

      expect(find.text('GeoTag Capture'), findsOneWidget);
      expect(find.text('Live Camera Viewfinder'), findsOneWidget);
      expect(find.text('Last Cached Capture (Offline Ready)'), findsOneWidget);
      expect(find.text('No cached photo yet'), findsOneWidget);
      expect(find.text('Get Current GPS'), findsOneWidget);
    });

    testWidgets('auto-loads cached photo metadata on startup without refresh',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'cached_last_image_path': '/non_existent_path/cached_photo.jpg',
        'cached_last_latitude': 3.001234,
        'cached_last_longitude': 101.709876,
        'cached_last_accuracy': 5.2,
        'cached_last_captured_at': '2026-11-29T03:00:00.000Z',
        'cached_last_location_status': 'GPS Tagged',
        'cached_last_synced_to_cloud': false,
      });

      await tester.pumpWidget(const GeoTagApp(autoInitCamera: false));
      await tester.pumpAndSettle();

      expect(find.text('Restored from SharedPreferences'), findsOneWidget);
      expect(find.text('Pending Cloud Sync'), findsOneWidget);
      expect(find.text('3.001234'), findsOneWidget);
      expect(find.text('101.709876'), findsOneWidget);
    });

    testWidgets('adapts to wide tablet/landscape screen without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GeoTagApp(autoInitCamera: false));
      await tester.pumpAndSettle();

      expect(find.text('GeoTag Capture'), findsOneWidget);
      expect(find.text('Capture Photo & Tag GPS'), findsOneWidget);
    });
  });
}
