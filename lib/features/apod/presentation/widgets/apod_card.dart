import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/apod.dart';

/// APOD entry: the picture runs full-bleed, edge to edge, because it
/// is the one bright moment on the screen. Title, a mono date caption
/// (the signature log line) and the explanation sit on quiet ink
/// below it. Videos are never rendered as images; a play affordance
/// and a "Watch video" button are shown instead (handled in
/// [ApodPage]).
class ApodCard extends StatelessWidget {
  const ApodCard({super.key, required this.apod, required this.media});

  final Apod apod;
  final Widget media;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = AppConfig.formatDate(apod.date);
    final copyright = apod.copyright;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(aspectRatio: 16 / 10, child: media),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text(apod.title, style: theme.textTheme.titleLarge),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            copyright != null && copyright.isNotEmpty
                ? '$date  ·  © $copyright'
                : date,
            style: AppTheme.monoMeta,
            semanticsLabel: 'Picture date $date',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Text(apod.explanation, style: theme.textTheme.bodyLarge),
        ),
      ],
    );
  }
}
