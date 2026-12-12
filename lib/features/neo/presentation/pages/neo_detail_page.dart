import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/near_earth_object.dart';

/// Detail view for one asteroid: full close-approach data,
/// diameter range and absolute magnitude.
class NeoDetailPage extends StatelessWidget {
  const NeoDetailPage({super.key, required this.neo});

  final NearEarthObject neo;

  static final NumberFormat _thousands = NumberFormat('#,##0');

  Future<void> _openJplLink(BuildContext context) async {
    final url = neo.nasaJplUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the JPL page.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hazardous = neo.isPotentiallyHazardous;
    final hazardColor = hazardous ? AppTheme.negative : AppTheme.positive;
    return Scaffold(
      appBar: AppBar(title: const Text('Asteroid')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(neo.name, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: hazardColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: hazardColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: hazardColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hazardous
                          ? 'Potentially hazardous'
                          : 'Not potentially hazardous',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: hazardColor,
                      ),
                    ),
                  ],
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
                    _DetailRow(
                      label: 'Close approach',
                      value:
                          neo.closeApproachDateFull ??
                          AppConfig.formatDate(neo.closeApproachDate),
                    ),
                    _DetailRow(label: 'Orbiting body', value: neo.orbitingBody),
                    _DetailRow(
                      label: 'Diameter',
                      value:
                          '${neo.diameterLabel} '
                          '(${neo.diameterMinKm.toStringAsFixed(3)}–'
                          '${neo.diameterMaxKm.toStringAsFixed(3)} km)',
                    ),
                    _DetailRow(
                      label: 'Absolute magnitude',
                      value: 'H ${neo.absoluteMagnitudeH}',
                    ),
                    _DetailRow(
                      label: 'Miss distance',
                      value:
                          '${_thousands.format(neo.missDistanceKm)} km'
                          '${neo.missDistanceLunar != null ? ' (${neo.missDistanceLunar!.toStringAsFixed(1)} lunar distances)' : ''}',
                    ),
                    _DetailRow(
                      label: 'Relative velocity',
                      value:
                          '${_thousands.format(neo.relativeVelocityKmh)} km/h'
                          '${neo.relativeVelocityKms != null ? ' (${neo.relativeVelocityKms!.toStringAsFixed(2)} km/s)' : ''}',
                    ),
                    _DetailRow(label: 'NASA ID', value: neo.id),
                  ],
                ),
              ),
            ),
            if (neo.nasaJplUrl != null && neo.nasaJplUrl!.isNotEmpty) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _openJplLink(context),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('View on NASA JPL database'),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Data from NASA NeoWs (Near Earth Object Web Service). '
              'Diameter is an estimate based on brightness.',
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
            width: 132,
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
