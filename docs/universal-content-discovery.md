# Universal content discovery

## Purpose

MovieBox search should not depend on one catalogue endpoint. It combines the global metadata catalogue with the catalogues exposed by enabled Stremio-compatible addons configured in the app. The intent is to reduce missed discovery results while keeping source provenance and playback rights separate.

## Discovery flow

1. Query Cinemeta for movie and series metadata.
2. Load manifests for enabled configured addons, using the last known-good manifest only while it is within the existing seven-day stale limit.
3. Discover catalogue IDs, media types and optional search support from each manifest.
4. Query only catalogues whose manifest declares both the catalog resource and the search extra. The app does not guess undocumented search endpoints.
5. Run requests with a bounded worker pool. Current limits are 64 configured addons considered, 128 provider catalogue/type search requests, 8 concurrent requests and 400 returned results.
6. Merge duplicates using source IDs and a normalized title/year alias. Merge non-empty descriptions, artwork, ratings, genres and source names instead of discarding useful metadata.
7. Display source attribution and label results as metadata-only. A metadata result is not proof of a stream, subscription, rights or availability.

## Source health and failover

- Each source has an in-memory health record keyed by a sanitized display label and hostname. Complete URLs, URL paths, query strings, credentials and playlist contents are not used as health keys.
- Failed sources enter exponential cooldown beginning at 15 seconds and capped at 5 minutes. A later successful response resets the failure counter.
- A temporarily unavailable addon can continue to contribute manifest-defined catalogues from its last known-good manifest while that manifest remains inside the seven-day stale window.
- A failed or empty source does not prevent other sources from being queried. Fallback URLs in catalogue rows are still attempted when the primary source fails or returns no entries.
- Health state is intentionally not persisted. It resets with the app process and cannot leak provider configuration into preferences or telemetry.

## Adding sources

Use the in-app Addons screen to configure an addon manifest URL that you are authorised to use. Keep provider configuration links and credentials private. The manifest must declare catalogue resources and search support for the catalogues to participate in Universal Search. Sources that expose browse-only catalogues can still appear in their catalogue hub, but are not queried through an invented search route.

## Safety and scope

This implementation does not scrape behind logins, evade paywalls, bypass DRM or regional restrictions, rotate hidden tracking domains, proxy third-party streams, or follow covert redirects. Requests go to the source endpoints explicitly configured or shipped as documented catalogue sources. Any redirects and transport security remain subject to the app's HTTP client and Android network-security policy.

A catalogue may be incomplete, offline, stale, region-limited or merely community-maintained. The app must keep metadata discovery, source availability, provider entitlement and actual playback as separate states. A result is playable only after the existing provider/playback checks independently succeed.
