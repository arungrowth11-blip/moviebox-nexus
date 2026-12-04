# MovieBox Nexus OS

MovieBox Nexus OS is a Flutter application for Android phones and Android TV. It combines manifest-driven VOD discovery, worldwide Live TV discovery, user-configured media sources, and a native Android torrent-to-HTTP playback bridge.

> **Release status:** Source-level features and CI checks are still under validation. Do not treat a green unit-test run or an emulator APK as proof of production release readiness. See [Final hardening and release acceptance](docs/final-hardening-release-gates.md).

## Build and test

The repository CI pins Flutter 3.50.0 and Java 21 and builds a signed release APK using the configured signing material.

For a local development build:

1. Install Flutter 3.50.0, Android SDK/platform tools, Java 21, and Python 3.
2. Run `flutter pub get`.
3. Run `dart format --output=none --set-exit-if-changed lib test integration_test`.
4. Run `flutter analyze`.
5. Run `flutter test`.
6. Run the native Android JVM tests through the Android Gradle project.
7. Run `flutter build apk --release` with a valid signing configuration.

The GitHub Actions workflow additionally verifies the exact checked-out source SHA, sanitizes diagnostic output, builds and verifies the release APK certificate, installs and launches that exact APK in an emulator, and runs the seeded-torrent/Media3 integration test. A CI success is necessary but does not replace the physical-device checks below.

## App capabilities

- **Navigation:** Home, Theaters, Anime, Mood, Live TV, OTT Hubs, and Addons.
- **Universal VOD discovery:** Search fans out to Cinemeta and up to 64 enabled Stremio-compatible addons, querying only manifest-declared catalog/search capabilities. Requests use bounded concurrency, per-source exponential cooldown/retry and stale-manifest fallback. Results are deduplicated across source IDs and normalized title/year, with richer metadata merged and source names shown. Per-search bounds are 128 provider catalogue/type requests, 8 concurrent requests and 400 results. This improves coverage but cannot guarantee that every title exists in a connected catalogue.
- **Playback separation:** Catalog metadata is never treated as a playable stream. A title is playable only when a configured provider separately returns a valid, permitted media resource.
- **India and global shelves:** India-specific catalogs are shown only when a configured source declares them. Global shelves are labelled Global; an empty/offline feed remains empty and shows retry/configuration guidance instead of fabricated titles.
- **Playback:** Direct HTTP(S) media can use the in-app player. Android includes an embedded libtorrent bridge that exposes verified torrent pieces through a local HTTP byte-range endpoint for Media3 playback. A successful torrent metadata lookup or HTTP range response alone is not accepted as sustained playback; playback-clock, seek, cleanup, and lifecycle checks remain required.
- **Live TV:** M3U/M3U8 URL and file imports, playlist parsing, country/category/language enrichment, search/filtering, health checks, and declared XMLTV Now/Next data are supported. Public feed entries remain candidates until their provenance and live reachability are checked.
- **Android TV:** Player OSD and remote navigation support are implemented in source, including media play/pause commands, D-pad handling, player Back navigation, and tab-history handling. Physical Android TV acceptance is still required.
- **Diagnostics:** Bounded failure reports are retained in app-private storage and sanitized across Dart, Kotlin, Python CI, and the upload boundary.

## Security and provider boundaries

- Android global cleartext traffic is disabled. Emulator loopback exceptions are limited to the local CI fixture.
- Cross-origin or TLS-downgrade redirects strip authorization, cookies, and referrer headers. Media3 receives only an allowlist of non-sensitive request headers.
- Credential-bearing user playlist URLs and imported provider content are stored through the Android Keystore-backed vault; SharedPreferences holds opaque IDs and non-secret metadata. Credentials must never be copied into analytics, logs, GitHub, or MovieBox servers.
- A paid playlist is not entitled merely because credentials are present or a URL responds. The user's own provider source, accepted provider authentication, valid media resource, and safe playback request must all be established. The provider's terms and territorial restrictions continue to apply.
- Protected/encrypted HLS/DASH content is rejected unless a supported, provider-authorised playback configuration exists. DRM bypass, licence spoofing, credential sharing, geoblock circumvention, and mirror-stream substitution are not supported.
- Public/community playlist membership and a successful probe do not establish copyright, broadcast rights, or entitlement. Keep community/unverified and paid-pending sources labelled honestly.
- GitHub handset-diagnostic upload stays disabled until the user configures a GitHub App and dedicated private diagnostics repository and completes device authorization. No GitHub PAT, private key, client secret, or long-lived token belongs in the APK.

## Explicitly not yet supported or not release-accepted

- Direct authenticated Xtream-style API login; user-provided M3U/M3U8 subscription playlist import is the current supported route.
- Provider-issued DRM licence URL/scheme/header/session configuration for Media3.
- An authoritative global territorial-rights database or complete provider-by-country VOD availability map.
- Complete official provider deep-link coverage and region-specific VOD fallbacks.
- A full, independently verified classification of every public Live TV entry as official-free.
- Physical Android phone acceptance: first frame, sustained playback, seek, exit/cleanup, and background/resume.
- Physical Android TV acceptance: OSD hide/reveal, OK/play/pause, D-pad seek, player Back to source list, tab Back history, and root exit confirmation.
- Real owner-authorised paid-provider entitlement testing and representative live-feed/EPG acceptance.

These are release gates, not reasons to insert mock titles, dummy streams, shared subscriptions, or unsupported provider claims.

## Source references

- [Final hardening and release acceptance](docs/final-hardening-release-gates.md)
- [Private playback diagnostics upload configuration](docs/private-playback-diagnostics-upload.md)
- [Universal content discovery engine](docs/universal-content-discovery.md)
