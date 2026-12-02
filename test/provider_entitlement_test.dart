import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/iptv/provider_entitlement.dart';

void main() {
  group('userProviderStreamHasVerifiedEntitlement', () {
    test('requires a user-owned source, credential evidence and valid media', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: true,
          credentialEvidencePresent: true,
          mediaProbePassed: true,
        ),
        isTrue,
      );
    });

    test('does not treat a credential string alone as entitlement', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: true,
          credentialEvidencePresent: true,
          mediaProbePassed: false,
        ),
        isFalse,
      );
    });

    test('does not treat a public directory feed as a paid entitlement', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: false,
          credentialEvidencePresent: true,
          mediaProbePassed: true,
        ),
        isFalse,
      );
    });

    test('does not infer entitlement from an imported uncredentialed file', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: true,
          credentialEvidencePresent: false,
          mediaProbePassed: true,
        ),
        isFalse,
      );
    });
  });

  test('shows separate paid, app-link, region and offline states', () {
    expect(
      liveTvAccessStateLabel(
        accessState: 'paid_subscription_pending',
        mediaProbePassed: true,
      ),
      contains('entitlement not verified'),
    );
    expect(
      liveTvAccessStateLabel(
        accessState: 'app_link',
        mediaProbePassed: false,
      ),
      contains('provider app/site'),
    );
    expect(
      liveTvAccessStateLabel(
        accessState: 'region_limited',
        mediaProbePassed: false,
      ),
      contains('Region-limited'),
    );
    expect(
      liveTvAccessStateLabel(accessState: 'offline', mediaProbePassed: false),
      contains('Offline/intermittent'),
    );
  });

  test('renders declared EPG now/next without inventing empty programmes', () {
    expect(
      liveTvEpgDisplayLines(<String, String>{
        'nowProgramme': 'World News',
        'nextProgramme': 'Weather',
      }),
      <String>['NOW · World News', 'NEXT · Weather'],
    );
    expect(liveTvEpgDisplayLines(<String, String>{}), isEmpty);
  });
}
