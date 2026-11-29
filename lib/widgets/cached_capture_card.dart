import 'dart:io';

import 'package:flutter/material.dart';

import '../models/geo_photo_record.dart';

/// Displays the last captured photo and its tagged GPS coordinates retrieved
/// from SharedPreferences. Persists across offline usage and full app restarts.
class CachedCaptureCard extends StatelessWidget {
  const CachedCaptureCard({
    super.key,
    required this.record,
    required this.isLoadingCache,
    required this.restoredOnStartup,
    required this.onClearCache,
  });

  final GeoPhotoRecord? record;
  final bool isLoadingCache;
  final bool restoredOnStartup;
  final VoidCallback onClearCache;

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
          Row(
            children: [
              Icon(Icons.sd_storage_outlined, color: colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Last Cached Capture (Offline Ready)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              if (record != null)
                TextButton.icon(
                  onPressed: onClearCache,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    foregroundColor: colorScheme.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoadingCache)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Loading cached data from SharedPreferences...'),
                  ],
                ),
              ),
            )
          else if (record == null)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_back_outlined,
                    size: 44,
                    color: colorScheme.outline,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No cached photo yet',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Capture a photo above. Its local file path and GPS coordinates will be saved in SharedPreferences automatically.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            _buildRecordContent(context, record!),
        ],
      ),
    );
  }

  Widget _buildRecordContent(BuildContext context, GeoPhotoRecord item) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final photoFile = File(item.imagePath);
    final fileExists = photoFile.existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatusChip(
              icon: restoredOnStartup
                  ? Icons.restore
                  : Icons.check_circle_outline,
              label: restoredOnStartup
                  ? 'Restored from SharedPreferences'
                  : 'Saved to SharedPreferences',
              backgroundColor: Colors.teal.shade50,
              foregroundColor: Colors.teal.shade900,
            ),
            _StatusChip(
              icon: item.isSyncedToCloud
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_queue_outlined,
              label: item.isSyncedToCloud
                  ? 'Synced to Cloud'
                  : 'Pending Cloud Sync',
              backgroundColor: Colors.amber.shade50,
              foregroundColor: Colors.amber.shade900,
            ),
            _StatusChip(
              icon: item.hasCoordinates
                  ? Icons.location_on_outlined
                  : Icons.location_off_outlined,
              label: item.locationStatus,
              backgroundColor: item.hasCoordinates
                  ? Colors.green.shade50
                  : Colors.orange.shade50,
              foregroundColor: item.hasCoordinates
                  ? Colors.green.shade900
                  : Colors.orange.shade900,
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Captured Photo Preview Container
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 210,
            width: double.infinity,
            color: colorScheme.surfaceContainerHighest,
            child: fileExists
                ? Image.file(
                    photoFile,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildMissingPhotoPlaceholder(
                        context,
                        'Unable to render cached image.',
                      );
                    },
                  )
                : _buildMissingPhotoPlaceholder(
                    context,
                    'Cached image path found, but file is no longer on device.',
                  ),
          ),
        ),
        const SizedBox(height: 12),
        // Metadata Container using Column & Row
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              _MetadataRow(
                icon: Icons.my_location,
                label: 'Latitude',
                value: item.formattedLatitude,
              ),
              const Divider(height: 14),
              _MetadataRow(
                icon: Icons.explore_outlined,
                label: 'Longitude',
                value: item.formattedLongitude,
              ),
              const Divider(height: 14),
              _MetadataRow(
                icon: Icons.gps_fixed,
                label: 'Accuracy',
                value: item.formattedAccuracy,
              ),
              const Divider(height: 14),
              _MetadataRow(
                icon: Icons.schedule,
                label: 'Captured At',
                value: item.formattedTimestamp,
              ),
              const Divider(height: 14),
              _MetadataRow(
                icon: Icons.folder_outlined,
                label: 'Cached Path',
                value: item.imagePath,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMissingPhotoPlaceholder(BuildContext context, String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 40,
              color: colorScheme.error,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foregroundColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.maxLines = 1,
  });

  final IconData icon;
  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
