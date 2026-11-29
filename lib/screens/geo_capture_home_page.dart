import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../viewmodels/geo_capture_view_model.dart';
import '../widgets/cached_capture_card.dart';
import '../widgets/camera_preview_card.dart';
import '../widgets/gps_status_card.dart';

/// Main screen integrating:
/// 1. Responsive layout using Row, Column, Container, Image, Button (zero overflow)
/// 2. Live Camera (`camera` package from Week 6) with explicit permission handling
/// 3. GPS Sensor (`geolocator` package from Week 6) with graceful denial handling
/// 4. Offline-ready local caching (`SharedPreferences`) auto-loaded on app restart
class GeoCaptureHomePage extends StatefulWidget {
  const GeoCaptureHomePage({
    super.key,
    this.viewModel,
    this.autoInitCamera = true,
  });

  final GeoCaptureViewModel? viewModel;
  final bool autoInitCamera;

  @override
  State<GeoCaptureHomePage> createState() => _GeoCaptureHomePageState();
}

class _GeoCaptureHomePageState extends State<GeoCaptureHomePage>
    with WidgetsBindingObserver {
  late final GeoCaptureViewModel _viewModel;
  late final bool _ownsViewModel;

  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  int _selectedCameraIndex = 0;

  bool _isInitializingCamera = false;
  bool _isCameraInitialized = false;
  bool _cameraPermissionDenied = false;
  bool _cameraPermissionPermanentlyDenied = false;
  String? _cameraErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? GeoCaptureViewModel();
    _viewModel.addListener(_onViewModelChanged);

    // Automatically restore last cached photo & GPS coordinates on startup
    _viewModel.initialize();

    if (widget.autoInitCamera) {
      _setupCameras();
    }
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (state == AppLifecycleState.inactive &&
        controller != null &&
        controller.value.isInitialized) {
      controller.dispose();
      _cameraController = null;
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
    } else if (state == AppLifecycleState.resumed && widget.autoInitCamera) {
      if (!_isCameraInitialized && !_isInitializingCamera) {
        _setupCameras();
      }
    }
  }

  /// Requests Camera permission explicitly and initializes CameraController.
  /// Handles permission denial gracefully without crashing.
  Future<void> _setupCameras() async {
    if (_isInitializingCamera) return;

    setState(() {
      _isInitializingCamera = true;
      _cameraErrorMessage = null;
      _cameraPermissionDenied = false;
      _cameraPermissionPermanentlyDenied = false;
    });

    try {
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }

      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _isInitializingCamera = false;
          _isCameraInitialized = false;
          _cameraPermissionDenied = true;
          _cameraPermissionPermanentlyDenied = status.isPermanentlyDenied;
          _cameraErrorMessage = status.isPermanentlyDenied
              ? 'Camera permission is permanently denied. Please enable it in App Settings.'
              : 'Camera permission was denied. Tap Retry to grant access.';
        });
        return;
      }

      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializingCamera = false;
          _isCameraInitialized = false;
          _cameraErrorMessage =
              'No camera detected on this device or emulator.';
        });
        return;
      }

      await _initCameraController(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _isCameraInitialized = false;
        _cameraErrorMessage = 'Unable to start camera: $e';
      });
    }
  }

  Future<void> _initCameraController(
    CameraDescription cameraDescription,
  ) async {
    final previousController = _cameraController;
    _cameraController = null;
    if (previousController != null) {
      await previousController.dispose();
    }

    // ResolutionPreset.medium + enableAudio: false (follows Week 6 tutorial)
    final controller = CameraController(
      cameraDescription,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    _cameraController = controller;

    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _isInitializingCamera = false;
        _cameraErrorMessage = null;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      final isAccessError =
          e.code.toLowerCase().contains('access') ||
          e.code.toLowerCase().contains('permission');
      setState(() {
        _isCameraInitialized = false;
        _isInitializingCamera = false;
        _cameraPermissionDenied = isAccessError;
        _cameraErrorMessage = isAccessError
            ? 'Camera access was denied (${e.description ?? e.code}).'
            : 'Camera error: ${e.description ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = false;
        _isInitializingCamera = false;
        _cameraErrorMessage = 'Error initializing camera: $e';
      });
    }
  }

  Future<void> _toggleCamera() async {
    if (_cameras.length < 2 || _isInitializingCamera) return;
    setState(() {
      _isCameraInitialized = false;
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    });
    await _initCameraController(_cameras[_selectedCameraIndex]);
  }

  Future<void> _handleCaptureAndTag() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      final record = await _viewModel.captureAndSavePhoto(
        takePicture: () => controller.takePicture(),
      );

      if (!mounted || record == null) return;

      // Haptic confirmation (Chapter 5 best practice)
      await HapticFeedback.mediumImpact();

      if (!mounted) return;
      final message = record.hasCoordinates
          ? 'Photo & GPS cached locally (${record.formattedLatitude}, ${record.formattedLongitude}).'
          : 'Photo cached locally (${record.locationStatus}).';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: record.hasCoordinates ? Colors.teal : Colors.orange,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Capture failed safely: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleClearCache() async {
    await _viewModel.clearCache();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Local SharedPreferences cache cleared.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  String get _lensLabel {
    if (_cameras.isEmpty) return 'Camera';
    return _cameras[_selectedCameraIndex].lensDirection ==
            CameraLensDirection.front
        ? 'Front Camera'
        : 'Back Camera';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _viewModel.removeListener(_onViewModelChanged);
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraCard = CameraCaptureCard(
      controller: _cameraController,
      isCameraInitialized: _isCameraInitialized,
      isInitializingCamera: _isInitializingCamera,
      isCapturing: _viewModel.isCapturing,
      canSwitchCamera: _cameras.length > 1,
      lensLabel: _lensLabel,
      cameraPermissionDenied: _cameraPermissionDenied,
      cameraPermissionPermanentlyDenied: _cameraPermissionPermanentlyDenied,
      errorMessage: _cameraErrorMessage,
      onCapturePressed: _handleCaptureAndTag,
      onSwitchCamera: _toggleCamera,
      onRetryCamera: _setupCameras,
      onOpenAppSettings: openAppSettings,
    );

    final cachedCard = CachedCaptureCard(
      record: _viewModel.cachedRecord,
      isLoadingCache: _viewModel.isLoadingCache,
      restoredOnStartup: _viewModel.restoredFromCacheOnStartup,
      onClearCache: _handleClearCache,
    );

    final gpsCard = GpsStatusCard(
      position: _viewModel.livePosition,
      isLiveTracking: _viewModel.isLiveTracking,
      isLoadingLocation: _viewModel.isLoadingLocation,
      statusMessage: _viewModel.locationStatusMessage,
      accessState: _viewModel.locationAccessState,
      needsRecovery: _viewModel.needsLocationRecovery,
      onGetCurrentLocation: _viewModel.fetchCurrentLocation,
      onStartLiveTracking: _viewModel.startLiveTracking,
      onStopLiveTracking: _viewModel.stopLiveTracking,
      onOpenSettings: _viewModel.openLocationSettings,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'GeoTag Capture',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'SSW3401 Lab 1 • Camera, GPS & Local Cache',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 1,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: cameraCard),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              cachedCard,
                              const SizedBox(height: 16),
                              gpsCard,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        cameraCard,
                        const SizedBox(height: 16),
                        cachedCard,
                        const SizedBox(height: 16),
                        gpsCard,
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}
