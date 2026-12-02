/// Fail-closed entitlement rule for user-supplied provider playlists.
///
/// A user-owned source, credential text, or a reachable stream alone is not
/// entitlement proof. The provider-authenticated playlist request must be
/// explicitly accepted, the selected media resource must pass its own probe,
/// and playback must not need unsafe credentials forwarded to Media3.
/// This does not override provider terms or territorial restrictions.
bool userProviderStreamHasVerifiedEntitlement({
  required bool userSuppliedProviderSource,
  required bool providerAuthenticationAccepted,
  required bool credentialEvidencePresent,
  required bool mediaProbePassed,
  required bool playbackCredentialSafe,
}) {
  return userSuppliedProviderSource &&
      providerAuthenticationAccepted &&
      credentialEvidencePresent &&
      mediaProbePassed &&
      playbackCredentialSafe;
}

/// Stable, explicit Live TV state labels. Unknown rights are never labelled
/// official-free, and a mere URL reachability check is never entitlement.
String liveTvAccessStateLabel({
  required String accessState,
  required bool mediaProbePassed,
}) {
  switch (accessState) {
    case 'playable_with_entitlement':
      return mediaProbePassed
          ? 'Playable with your subscription · provider playlist authentication and stream probe passed; regional terms still apply'
          : 'Paid — subscription required · stream not verified';
    case 'paid_subscription_pending':
      return 'Paid — subscription required · provider entitlement not verified; use the provider app/site';
    case 'official_free':
      return mediaProbePassed
          ? 'Official free · source evidence and live stream probe passed'
          : 'Official free · stream not checked';
    case 'app_link':
      return 'Open provider app/site · no authorised in-app stream';
    case 'region_limited':
      return 'Region-limited · unavailable in the current region';
    case 'offline':
      return 'Offline/intermittent · last stream probe failed';
    case 'community_unverified':
    default:
      return mediaProbePassed
          ? 'Community/unverified · stream reachable; rights not verified'
          : 'Community/unverified · not checked';
  }
}


/// Prefer explicit playlist language metadata. When absent, use the
/// iptv-org feed's declared ISO 639-3 language codes and its language index.
String resolveLiveTvLanguageLabels({
  required String explicitLanguage,
  required Iterable<String> feedLanguageCodes,
  required Map<String, dynamic> languageNames,
}) {
  final explicit = explicitLanguage.trim();
  if (explicit.isNotEmpty) return explicit;
  final names = feedLanguageCodes
      .map((code) => code.trim().toLowerCase())
      .where((code) => code.isNotEmpty)
      .map((code) => (languageNames[code] ?? code).toString())
      .toSet()
      .toList();
  return names.join(', ');
}

/// Directory website URLs are untrusted metadata. Only HTTPS destinations
/// may be opened, and the UI must label them as directory-listed rather than
/// independently verified official links.
Uri? parseDirectoryWebsite(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      uri.scheme.toLowerCase() != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

/// EPG values are display data only; missing programmes remain absent.
List<String> liveTvEpgDisplayLines(Map<String, String> channel) {
  final now = (channel['nowProgramme'] ?? '').trim();
  final next = (channel['nextProgramme'] ?? '').trim();
  return <String>[
    if (now.isNotEmpty) 'NOW · $now',
    if (next.isNotEmpty) 'NEXT · $next',
  ];
}
