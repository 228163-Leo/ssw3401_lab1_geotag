import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Camera viewfinder and shutter panel built on the Week 6 CameraPage tutorial
/// (`camera` package) with explicit permission denial handling and responsive
/// sizing to guarantee zero RenderFlex overflows.
class CameraCaptureCard extends StatelessWidget {
  const CameraCaptureCard({
    super.key,
    required this.controller,
    required this.isCameraInitialized,
    required this.isInitializingCamera,
    required this.isCapturing,
    required this.canSwitchCamera,
    required this.lensLabel,
    required this.cameraPermissionDenied,
    required this.cameraPermissionPermanentlyDenied,
    required this.errorMessage,
    required this.onCapturePressed,
    required this.onSwitchCamera,
    required this.onRetryCamera,
    required this.onOpenAppSettings,
  });

  final CameraController? controller;
  final bool isCameraInitialized;
  final bool isInitializingCamera;
  final bool isCapturing;
  final bool canSwitchCamera;
  final String lensLabel;
  final bool cameraPermissionDenied;
  final bool cameraPermissionPermanentlyDenied;
  final String? errorMessage;
  final VoidCallback onCapturePressed;
  final VoidCallback onSwitchCamera;
  final VoidCallback onRetryCamera;
  final VoidCallback onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            children: [
              Icon(Icons.camera_alt_outlined, color: colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Live Camera Viewfinder',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (canSwitchCamera)
                IconButton(
                  onPressed:
                      isCameraInitialized && !isCapturing ? onSwitchCamera : null,
                  icon: const Icon(Icons.flip_camera_ios_outlined),
                  tooltip: 'Switch Front / Back Camera',
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Camera Preview Viewport (bounded aspect ratio prevents overflow)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                color: Colors.black,
                child: _buildViewportContent(context),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Primary Capture Action Button (accessible >= 48dp touch target)
          ElevatedButton.icon(
            onPressed:
                isCameraInitialized && !isCapturing ? onCapturePressed : null,
            icon: isCapturing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.camera_rounded),
            label: Text(
              isCapturing
                  ? 'Capturing & Tagging GPS...'
                  : 'Capture Photo & Tag GPS',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewportContent(BuildContext context) {
    if (isInitializingCamera) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 12),
            Text(
              'Initializing camera...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (cameraPermissionDenied || errorMessage != null) {
      return Container(
        color: Colors.grey.shade900,
        padding: const EdgeInsets.all(16),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  cameraPermissionDenied
                      ? Icons.no_photography_outlined
                      : Icons.videocam_off_outlined,
                  size: 42,
                  color: Colors.orangeAccent,
                ),
                const SizedBox(height: 10),
                Text(
                  errorMessage ??
                      'Camera permission is required to preview and capture photos.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onRetryCamera,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Request / Retry'),
                    ),
                    if (cameraPermissionPermanentlyDenied ||
                        cameraPermissionDenied)
                      OutlinedButton.icon(
                        onPressed: onOpenAppSettings,
                        icon: const Icon(Icons.settings, size: 18),
                        label: const Text('App Settings'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!isCameraInitialized || controller == null) {
      return const Center(
        child: Text(
          'Camera unavailable',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: controller!.value.previewSize?.height ?? 480,
            height: controller!.value.previewSize?.width ?? 640,
            child: CameraPreview(controller!),
          ),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videocam, color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  lensLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
