import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/network_image.dart';
import '../../../saved/data/saved_repository.dart';
import '../../../saved/domain/entities/saved_item.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../domain/entities/mars_photo.dart';

/// Full-screen view of one Mars photo with its details.
class MarsPhotoDetailPage extends StatelessWidget {
  const MarsPhotoDetailPage({
    super.key,
    required this.photo,
    this.savedRepository,
  });

  final MarsPhoto photo;

  /// Saved-items repository for the heart button. A real one is
  /// created when none is supplied, so the button works everywhere.
  final SavedRepository? savedRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(photo.cameraFullName),
        actions: [
          SaveButton(
            item: SavedItem.fromMarsPhoto(photo),
            repository: savedRepository,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: NasaNetworkImage(
                  imageUrl: photo.imgSrc,
                  semanticLabel:
                      'Mars photo, Sol ${photo.sol}, '
                      '${photo.cameraFullName}',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailRow(label: 'Rover', value: photo.roverName),
                    _DetailRow(label: 'Rover status', value: photo.roverStatus),
                    _DetailRow(label: 'Camera', value: photo.cameraFullName),
                    _DetailRow(label: 'Camera code', value: photo.cameraName),
                    _DetailRow(label: 'Sol', value: '${photo.sol}'),
                    _DetailRow(
                      label: 'Earth date',
                      value: AppConfig.formatDate(photo.earthDate),
                    ),
                    _DetailRow(label: 'Photo ID', value: '${photo.id}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Photo by NASA / JPL-Caltech, via the Mars Rover Photos API.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFeatures: AppTheme.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
