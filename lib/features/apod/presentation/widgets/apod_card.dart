import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../domain/entities/apod.dart';

/// Reusable APOD card: media on top, title/date/copyright below.
/// Videos are never rendered as images — a play affordance and a
/// "Watch video" button are shown instead (handled in [ApodPage]).
class ApodCard extends StatelessWidget {
  const ApodCard({super.key, required this.apod, required this.media});

  final Apod apod;
  final Widget media;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 16 / 10, child: media),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(apod.title, style: theme.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              AppConfig.formatDate(apod.date),
              style: theme.textTheme.bodySmall,
              semanticsLabel: 'Picture date ${AppConfig.formatDate(apod.date)}',
            ),
          ),
          if (apod.copyright != null && apod.copyright!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                '© ${apod.copyright}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Text(apod.explanation, style: theme.textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
