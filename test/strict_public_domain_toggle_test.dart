import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moviebox_nexus/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Strict Public Domain / CC0 Toggle', () {
    test(
      'CatalogEngine defaults strictPublicDomainOnly to false and toggles cleanly',
      () {
        final engine = CatalogEngine();
        expect(engine.strictPublicDomainOnly, isFalse);

        engine.strictPublicDomainOnly = true;
        expect(engine.strictPublicDomainOnly, isTrue);

        engine.strictPublicDomainOnly = false;
        expect(engine.strictPublicDomainOnly, isFalse);
      },
    );

    test('SharedPreferences persists strict_public_domain_only key', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getBool('strict_public_domain_only') ?? false, isFalse);

      await prefs.setBool('strict_public_domain_only', true);
      expect(prefs.getBool('strict_public_domain_only'), isTrue);

      await prefs.setBool('strict_public_domain_only', false);
      expect(prefs.getBool('strict_public_domain_only'), isFalse);
    });

    test(
      'declaredPublicDomainRights detects explicit CC0/Public Domain maps',
      () {
        final unverified = <String, dynamic>{
          'url': 'https://example.com/stream.mp4',
          'title': 'Regular Addon Stream',
        };
        final cc0 = <String, dynamic>{
          'url': 'https://example.com/pd.mp4',
          'title': 'Classic Film (CC0)',
          'rights': 'CC0',
        };

        expect(declaredPublicDomainRights(unverified), isNull);
        expect(declaredPublicDomainRights(cc0), isNotNull);
      },
    );
  });
}
