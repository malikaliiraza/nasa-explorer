import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/network_image.dart';
import '../../../apod/domain/entities/apod.dart';
import '../../../apod/presentation/widgets/apod_card.dart';

/// Detail view for a saved APOD entry.
///
/// Rebuilt entirely from the saved payload — no network call is made.
/// The picture, title and explanation are shown exactly as saved.
class SavedApodDetailPage extends StatelessWidget {
  const SavedApodDetailPage({super.key, required this.apod});

  final Apod apod;

  Future<void> _openVideo(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the video link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget media;
    if (apod.isPlaceholder) {
      media = const ColoredBox(
        color: Color(0xFF0D1420),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.image_not_supported_outlined,
                  size: 56,
                  color: Colors.white70,
                  semanticLabel: 'Placeholder image from NASA',
                ),
                SizedBox(height: 12),
                Text(
                  'NASA placeholder image',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    } else if (apod.isVideo) {
      final thumb = apod.displayImageUrl;
      media = thumb != null
          ? NasaNetworkImage(
              imageUrl: thumb,
              semanticLabel: 'Video thumbnail for ${apod.title}',
            )
          : const ColoredBox(
              color: Color(0xFF0D1420),
              child: Center(
                child: Icon(
                  Icons.play_circle_outline,
                  size: 64,
                  color: Colors.white70,
                ),
              ),
            );
    } else {
      final imageUrl = apod.displayImageUrl ?? apod.url;
      media = NasaNetworkImage(imageUrl: imageUrl, semanticLabel: apod.title);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Saved picture')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: null,
              icon: const Icon(Icons.calendar_month_outlined, size: 20),
              label: Text('Picture date: ${AppConfig.formatDate(apod.date)}'),
            ),
            const SizedBox(height: 12),
            ApodCard(apod: apod, media: media),
            if (apod.isVideo) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openVideo(context, apod.url),
                  icon: const Icon(Icons.play_arrow, size: 20),
                  label: const Text('Watch video'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This saved picture is a video. Tap above to watch it in your browser.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
