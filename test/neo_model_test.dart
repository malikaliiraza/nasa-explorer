import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/features/neo/data/models/neo_model.dart';

/// Real-shaped payload from the live feed, 2026-11-26
/// (object 3063823 "(2000 WP19)", not hazardous).
const Map<String, dynamic> _neoJson = {
  'id': '3063823',
  'name': '(2000 WP19)',
  'absolute_magnitude_h': 22.7,
  'estimated_diameter': {
    'kilometers': {
      'estimated_diameter_min': 0.0766575574,
      'estimated_diameter_max': 0.1714115092,
    },
  },
  'is_potentially_hazardous_asteroid': false,
  'close_approach_data': [
    {
      'close_approach_date': '2026-11-26',
      'close_approach_date_full': '2026-Nov-26 22:10',
      'epoch_date_close_approach': 1795731000000,
      'miss_distance': {
        'astronomical': '0.4147750297',
        'kilometers': '62049460.972306739',
        'lunar': '161.3474865533',
      },
      'orbiting_body': 'Earth',
      'relative_velocity': {
        'kilometers_per_hour': '77656.3138277784',
        'kilometers_per_second': '21.5711982855',
      },
    },
  ],
  'nasa_jpl_url':
      'https://ssd.jpl.nasa.gov/tools/sbdb_lookup.html#/?sstr=3063823',
};

void main() {
  group('NeoModel.tryFromJson', () {
    test('parses a full feed entry, including string numbers', () {
      final neo = NeoModel.tryFromJson(_neoJson);
      expect(neo, isNotNull);
      expect(neo!.id, '3063823');
      expect(neo.name, '(2000 WP19)');
      expect(neo.absoluteMagnitudeH, 22.7);
      expect(neo.diameterMinKm, closeTo(0.0767, 0.0001));
      expect(neo.diameterMaxKm, closeTo(0.1714, 0.0001));
      expect(neo.isPotentiallyHazardous, isFalse);
      expect(neo.closeApproachDate, DateTime(2026, 11, 26));
      expect(neo.closeApproachDateFull, '2026-Nov-26 22:10');
      expect(neo.closeApproachEpochMs, 1795731000000);
      expect(neo.missDistanceKm, closeTo(62049460.97, 0.01));
      expect(neo.missDistanceLunar, closeTo(161.35, 0.01));
      expect(neo.relativeVelocityKmh, closeTo(77656.31, 0.01));
      expect(neo.relativeVelocityKms, closeTo(21.57, 0.01));
      expect(neo.orbitingBody, 'Earth');
      expect(neo.nasaJplUrl, contains('ssd.jpl.nasa.gov'));
    });

    test('parses the hazardous flag when true', () {
      final json = Map<String, dynamic>.from(_neoJson)
        ..['is_potentially_hazardous_asteroid'] = true
        ..['name'] = '217628 Lugh (1990 HA)';
      final neo = NeoModel.tryFromJson(json);
      expect(neo!.isPotentiallyHazardous, isTrue);
      expect(neo.name, '217628 Lugh (1990 HA)');
    });

    test('returns null when there is no close-approach data', () {
      final json = Map<String, dynamic>.from(_neoJson)
        ..['close_approach_data'] = [];
      expect(NeoModel.tryFromJson(json), isNull);

      final noKey = Map<String, dynamic>.from(_neoJson)
        ..remove('close_approach_data');
      expect(NeoModel.tryFromJson(noKey), isNull);
    });

    test('tolerates missing optional fields', () {
      final json = <String, dynamic>{
        'id': '123',
        'name': '(Test)',
        'close_approach_data': [
          {
            'close_approach_date': '2026-11-27',
            'miss_distance': {'kilometers': '1000'},
            'relative_velocity': {'kilometers_per_hour': '5000'},
            'orbiting_body': 'Earth',
          },
        ],
      };
      final neo = NeoModel.tryFromJson(json);
      expect(neo, isNotNull);
      expect(neo!.absoluteMagnitudeH, 0);
      expect(neo.diameterMinKm, 0);
      expect(neo.isPotentiallyHazardous, isFalse);
      expect(neo.closeApproachDateFull, isNull);
      expect(neo.missDistanceLunar, isNull);
      expect(neo.nasaJplUrl, isNull);
    });
  });

  group('NearEarthObject.diameterLabel', () {
    test('uses metres for sub-kilometre objects', () {
      final neo = NeoModel.tryFromJson(_neoJson)!;
      expect(neo.diameterLabel, '77–171 m');
    });

    test('uses kilometres for large objects', () {
      final json = Map<String, dynamic>.from(_neoJson);
      final diameter = Map<String, dynamic>.from(
        _neoJson['estimated_diameter'] as Map<String, dynamic>,
      );
      diameter['kilometers'] = {
        'estimated_diameter_min': 1.234,
        'estimated_diameter_max': 2.5,
      };
      json['estimated_diameter'] = diameter;
      final neo = NeoModel.tryFromJson(json)!;
      expect(neo.diameterLabel, '1.23–2.50 km');
    });
  });
}
