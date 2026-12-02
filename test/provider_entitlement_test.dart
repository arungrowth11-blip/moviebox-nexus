import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/iptv/provider_entitlement.dart';

void main() {
  group('userProviderStreamHasVerifiedEntitlement', () {
    test(
      'requires a user-owned source, credential evidence and valid media',
      () {
        expect(
          userProviderStreamHasVerifiedEntitlement(
            userSuppliedProviderSource: true,
            providerAuthenticationAccepted: true,
            credentialEvidencePresent: true,
            mediaProbePassed: true,
            playbackCredentialSafe: true,
          ),
          isTrue,
        );
      },
    );

    test(
      'does not accept credentials and a reachable stream without provider authentication acceptance',
      () {
        expect(
          userProviderStreamHasVerifiedEntitlement(
            userSuppliedProviderSource: true,
            providerAuthenticationAccepted: false,
            credentialEvidencePresent: true,
            mediaProbePassed: true,
            playbackCredentialSafe: true,
          ),
          isFalse,
        );
      },
    );

    test('does not treat a credential string alone as entitlement', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: true,
          providerAuthenticationAccepted: false,
          credentialEvidencePresent: true,
          mediaProbePassed: false,
          playbackCredentialSafe: true,
        ),
        isFalse,
      );
    });

    test('does not treat a public directory feed as a paid entitlement', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: false,
          providerAuthenticationAccepted: false,
          credentialEvidencePresent: true,
          mediaProbePassed: true,
          playbackCredentialSafe: true,
        ),
        isFalse,
      );
    });

    test(
      'does not mark paid playback when Media3 would need unsafe auth headers',
      () {
        expect(
          userProviderStreamHasVerifiedEntitlement(
            userSuppliedProviderSource: true,
            providerAuthenticationAccepted: false,
            credentialEvidencePresent: true,
            mediaProbePassed: true,
            playbackCredentialSafe: false,
          ),
          isFalse,
        );
      },
    );

    test('does not infer entitlement from an imported uncredentialed file', () {
      expect(
        userProviderStreamHasVerifiedEntitlement(
          userSuppliedProviderSource: true,
          providerAuthenticationAccepted: false,
          credentialEvidencePresent: false,
          mediaProbePassed: true,
          playbackCredentialSafe: true,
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
      liveTvAccessStateLabel(accessState: 'app_link', mediaProbePassed: false),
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

  group('Live TV metadata mapping', () {
    test('uses explicit M3U language before feed language', () {
      expect(
        resolveLiveTvLanguageLabels(
          explicitLanguage: 'Hindi',
          feedLanguageCodes: ['eng'],
          languageNames: {'eng': 'English'},
        ),
        'Hindi',
      );
    });

    test('maps declared feed ISO codes through the language index', () {
      expect(
        resolveLiveTvLanguageLabels(
          explicitLanguage: '',
          feedLanguageCodes: ['eng', 'hin', 'fra'],
          languageNames: {'eng': 'English', 'hin': 'Hindi', 'fra': 'French'},
        ),
        'English, Hindi, French',
      );
    });

    test('keeps an unknown declared language code rather than guessing', () {
      expect(
        resolveLiveTvLanguageLabels(
          explicitLanguage: '',
          feedLanguageCodes: ['zzx'],
          languageNames: const {},
        ),
        'zzx',
      );
    });

    test('rejects non-HTTPS or credential-bearing directory websites', () {
      expect(parseDirectoryWebsite('http://broadcaster.example'), isNull);
      expect(
        parseDirectoryWebsite('https://user:pass@broadcaster.example'),
        isNull,
      );
      expect(
        parseDirectoryWebsite('https://broadcaster.example/watch'),
        Uri.parse('https://broadcaster.example/watch'),
      );
    });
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
