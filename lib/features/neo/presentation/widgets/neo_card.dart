import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/near_earth_object.dart';

/// One asteroid in the feed list: name, hazard badge, size,
/// miss distance and speed.
class NeoCard extends StatelessWidget {
  const NeoCard({super.key, required this.neo, this.onTap});

  final NearEarthObject neo;
  final VoidCallback? onTap;

  static final NumberFormat _thousands = NumberFormat('#,##0');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hazardous = neo.isPotentiallyHazardous;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(neo.name, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(width: 8),
                  _HazardBadge(hazardous: hazardous),
                ],
              ),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.straighten_outlined,
                label: 'Diameter',
                value: neo.diameterLabel,
              ),
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.social_distance_outlined,
                label: 'Miss distance',
                value: '${_thousands.format(neo.missDistanceKm)} km',
              ),
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.speed_outlined,
                label: 'Speed',
                value: '${_thousands.format(neo.relativeVelocityKmh)} km/h',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HazardBadge extends StatelessWidget {
  const _HazardBadge({required this.hazardous});

  final bool hazardous;

  @override
  Widget build(BuildContext context) {
    // Colour is never the only signal: the label text differs too.
    // Quiet semantic tag: a small dot and text, not a glowing pill.
    final color = hazardous ? AppTheme.negative : AppTheme.positive;
    final label = hazardous ? 'Potentially hazardous' : 'Safe';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.textTheme.bodySmall?.color),
        const SizedBox(width: 8),
        SizedBox(
          width: 104,
          child: Text(label, style: theme.textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFeatures: AppTheme.tabular,
            ),
          ),
        ),
      ],
    );
  }
}
