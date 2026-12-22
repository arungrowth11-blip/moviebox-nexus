import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/catalog/india_catalog_policy.dart';

void main() {
  group('Indian catalogue source detection', () {
    test('recognises the seeded IndiaStreams addon', () {
      expect(
        isIndianCatalogSource(
          addonName: 'IndiaStreams',
          catalogName: 'Popular movies on Hotstar and SonyLiv',
          manifestUrl: 'https://indiastreams.example/manifest.json',
        ),
        isTrue,
      );
    });

    test('recognises regional language catalogue names', () {
      expect(
        isIndianCatalogSource(
          addonName: 'Regional Cinema',
          catalogName: 'Tamil and Telugu new releases',
          manifestUrl: 'https://catalog.example/manifest.json',
        ),
        isTrue,
      );
    });

    test('does not mislabel global Cinemeta catalogues as Indian', () {
      expect(
        isIndianCatalogSource(
          addonName: 'Cinemeta',
          catalogName: 'Popular Movies',
          manifestUrl: 'https://v3-cinemeta.strem.io/manifest.json',
        ),
        isFalse,
      );
    });
  });

  group('India restriction register', () {
    test('preserves the official 2024 and 2025 group sizes', () {
      expect(indiaRestrictedServiceGroups[0].services, hasLength(18));
      expect(indiaRestrictedServiceGroups[1].services, hasLength(25));
    });

    test('includes ShowHit from the official July 2025 report', () {
      expect(indiaRestrictedServiceGroups[1].services, contains('ShowHit'));
    });

    test('marks the five February 2026 names as press-reported', () {
      expect(indiaRestrictedServiceGroups[2].services, hasLength(5));
      expect(indiaRestrictedServiceGroups[2].basis, contains('news outlets'));
    });
  });
}
