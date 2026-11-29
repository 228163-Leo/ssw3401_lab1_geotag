import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/location_service.dart';

/// GPS sensor & permission panel extending the Week 6 GpsTrackingPage tutorial.
/// Demonstrates permission request, graceful denial recovery, one-time fetch,
/// and live continuous GPS tracking stream.
class GpsStatusCard extends StatelessWidget {
  const GpsStatusCard({
    super.key,
    required this.position,
    required this.isLiveTracking,
    required this.isLoadingLocation,
    required this.statusMessage,
    required this.accessState,
    required this.needsRecovery,
    required this.onGetCurrentLocation,
    required this.onStartLiveTracking,
    required this.onStopLiveTracking,
    required this.onOpenSettings,
  });

  final Position? position;
  final bool isLiveTracking;
  final bool isLoadingLocation;
  final String statusMessage;
  final LocationAccessState? accessState;
  final bool needsRecovery;
  final VoidCallback onGetCurrentLocation;
  final VoidCallback onStartLiveTracking;
  final VoidCallback onStopLiveTracking;
  final VoidCallback onOpenSettings;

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
          // Header Status Container
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isLiveTracking
                  ? Colors.teal.shade50
                  : needsRecovery
                      ? Colors.orange.shade50
                      : colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLiveTracking
                    ? Colors.teal.shade200
                    : needsRecovery
                        ? Colors.orange.shade200
                        : colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isLiveTracking
                      ? Icons.satellite_alt
                      : needsRecovery
                          ? Icons.warning_amber_rounded
                          : Icons.location_on_outlined,
                  color: isLiveTracking
                      ? Colors.teal
                      : needsRecovery
                          ? Colors.orange.shade800
                          : colorScheme.primary,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLiveTracking
                            ? 'LIVE GPS TRACKING ACTIVE'
                            : needsRecovery
                                ? 'LOCATION ACCESS REQUIRED'
                                : 'GPS SENSOR STATUS',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isLiveTracking
                              ? Colors.teal.shade800
                              : needsRecovery
                                  ? Colors.orange.shade900
                                  : colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusMessage,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (isLoadingLocation) ...[
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                ],
              ],
            ),
          ),

          // Actionable recovery bar when permission is denied or GPS is off
          if (needsRecovery) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: isLoadingLocation ? null : onGetCurrentLocation,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry Permission'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 44),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(
                    accessState == LocationAccessState.serviceDisabled
                        ? 'Open GPS Settings'
                        : 'Open App Settings',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 44),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // Live Coordinates Card Content
          Text(
            'Current Device GPS Readings',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
          const Divider(height: 18),
          _CoordinateRow(
            icon: Icons.my_location,
            label: 'Latitude',
            value: position != null
                ? position!.latitude.toStringAsFixed(6)
                : 'Not available',
          ),
          _CoordinateRow(
            icon: Icons.explore_outlined,
            label: 'Longitude',
            value: position != null
                ? position!.longitude.toStringAsFixed(6)
                : 'Not available',
          ),
          _CoordinateRow(
            icon: Icons.height,
            label: 'Altitude',
            value: position != null
                ? '${position!.altitude.toStringAsFixed(1)} m'
                : 'Not available',
          ),
          _CoordinateRow(
            icon: Icons.speed,
            label: 'Speed',
            value: position != null
                ? '${(position!.speed * 3.6).toStringAsFixed(1)} km/h'
                : 'Not available',
          ),
          _CoordinateRow(
            icon: Icons.gps_fixed,
            label: 'Accuracy',
            value: position != null
                ? '± ${position!.accuracy.toStringAsFixed(1)} m'
                : 'Not available',
          ),

          const SizedBox(height: 16),

          // Responsive Action Buttons (minimum 48dp touch targets per Ch 3)
          LayoutBuilder(
            builder: (context, constraints) {
              final useColumn = constraints.maxWidth < 360;
              final oneTimeButton = ElevatedButton.icon(
                onPressed: isLoadingLocation ? null : onGetCurrentLocation,
                icon: const Icon(Icons.pin_drop_outlined),
                label: const Text('Get Current GPS'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
              );

              final streamButton = isLiveTracking
                  ? ElevatedButton.icon(
                      onPressed: onStopLiveTracking,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Stop Live GPS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(48, 48),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: isLoadingLocation ? null : onStartLiveTracking,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Live GPS'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    );

              if (useColumn) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    oneTimeButton,
                    const SizedBox(height: 10),
                    streamButton,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: oneTimeButton),
                  const SizedBox(width: 10),
                  Expanded(child: streamButton),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CoordinateRow extends StatelessWidget {
  const _CoordinateRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.teal.shade700),
          const SizedBox(width: 10),
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
