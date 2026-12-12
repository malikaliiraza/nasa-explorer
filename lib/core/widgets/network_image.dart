import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cached network image with loading and error states.
/// Used for APOD photos so repeated visits do not re-download them.
class NasaNetworkImage extends StatelessWidget {
  const NasaNetworkImage({
    super.key,
    required this.imageUrl,
    this.semanticLabel,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final String? semanticLabel;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      placeholder: (context, url) => const ColoredBox(
        color: AppTheme.surface,
        child: Center(child: CircularProgressIndicator()),
      ),
      errorWidget: (context, url, error) => const ColoredBox(
        color: AppTheme.surface,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 40,
            color: AppTheme.mutedText,
            semanticLabel: 'Image could not be loaded',
          ),
        ),
      ),
      imageBuilder: (context, imageProvider) =>
          Image(image: imageProvider, fit: fit, semanticLabel: semanticLabel),
    );
  }
}
