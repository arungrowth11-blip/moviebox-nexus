/// Fail-closed entitlement rule for user-supplied provider playlists.
///
/// A credentials string or an imported playlist alone is not entitlement proof.
/// The provider must accept the user-supplied credentials on a media request,
/// and the app must receive a valid stream response. This does not override
/// provider terms or territorial restrictions.
bool userProviderStreamHasVerifiedEntitlement({
  required bool userSuppliedProviderSource,
  required bool credentialEvidencePresent,
  required bool mediaProbePassed,
}) {
  return userSuppliedProviderSource &&
      credentialEvidencePresent &&
      mediaProbePassed;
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
          ? 'Playable with your subscription · provider credentials accepted and stream probe passed; regional terms still apply'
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

/// EPG values are display data only; missing programmes remain absent.
List<String> liveTvEpgDisplayLines(Map<String, String> channel) {
  final now = (channel['nowProgramme'] ?? '').trim();
  final next = (channel['nextProgramme'] ?? '').trim();
  return <String>[
    if (now.isNotEmpty) 'NOW · $now',
    if (next.isNotEmpty) 'NEXT · $next',
  ];
}
