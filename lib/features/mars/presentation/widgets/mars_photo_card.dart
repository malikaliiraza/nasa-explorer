import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/network_image.dart';
import '../../domain/entities/mars_photo.dart';

/// One Mars photo in the grid: thumbnail with Sol and camera overlaid.
class MarsPhotoCard extends StatelessWidget {
  const MarsPhotoCard({super.key, required this.photo, this.onTap});

  final MarsPhoto photo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            NasaNetworkImage(
              imageUrl: photo.imgSrc,
              semanticLabel:
                  'Mars photo, Sol ${photo.sol}, ${photo.cameraFullName}',
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Sol ${photo.sol}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.primaryText,
                        fontFeatures: AppTheme.tabular,
                      ),
                    ),
                    Text(
                      photo.cameraName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
