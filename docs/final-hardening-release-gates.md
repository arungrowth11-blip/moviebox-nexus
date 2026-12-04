# Final hardening and release acceptance

This document records the current consolidated repair stack. It does not declare a release.

## Security fixes in this branch

- Android app-wide cleartext is disabled; only the Android emulator loopback endpoints used by the local test fixture are explicitly allowed.
- Live TV URL redirects are handled manually with a bounded redirect count. Authorization, proxy authorization, Cookie, Set-Cookie and Referer are stripped when a redirect or HLS child resource crosses an origin boundary.
- HLS variant and media-segment probes apply the same origin boundary.
- Media3 receives an allowlist of non-sensitive request headers only. It does not receive provider credentials or arbitrary addon headers.
- A user-owned paid playlist is not marked playable merely because credential text exists or a URL is reachable. For the supported credential-bearing M3U/M3U8 import path, the user-supplied provider playlist endpoint must accept the request and return a bounded, parseable M3U document; the selected channel must then pass an independent media-resource probe, and playback must not require unsafe credentials/headers to be forwarded to Media3. Local file imports and unverified feeds never satisfy provider authentication by themselves.
- If any of these checks fail, the entry remains visible as a paid subscription pending source and playback is blocked. The user must use the provider's own app/site.
- User provider playlist URLs and imported playlist bodies are stored in the Android Keystore-backed vault. SharedPreferences stores opaque vault IDs and non-secret metadata. Imported legacy plaintext files are verified in the vault before deletion.
- The old version-3 built-in Live TV cache is retired before use. Public feed documents containing credential-bearing URLs, Cookie/Authorization directives or malformed auth directives are not merged or cached in the version-4 public feed cache.
- Declared EPG retrieval is restricted to HTTPS, refuses credential-bearing EPG URLs, accepts a bounded number/size of feeds and bounded gzip expansion.
- Dart, Kotlin, Python CI and GitHub upload-boundary diagnostics redact URLs, Bearer/JWT values, credentials, complete Cookie/Set-Cookie lines, DRM licence fields and Android private storage paths.
- GitHub diagnostic upload remains disabled unless the user configures the public GitHub App client ID and a dedicated private repository and completes device authorization. Reports remain app-private otherwise.

## Functional changes

- Live TV can display channel country/category metadata from the public iptv-org indexes.
- Channel-language labels prefer explicit playlist metadata; otherwise they map declared iptv-org feed language codes through the language index. Unknown codes remain visible rather than being guessed.
- Declared XMLTV Now/Next data is rendered in the channel row; missing programmes are not fabricated.
- Directory-listed HTTPS broadcaster websites can be opened as directory links. They are not labelled as independently verified official provider deep links.

## Explicitly incomplete; do not infer support

- Direct authenticated Xtream-style API integration is not implemented. User-provided M3U/M3U8 URL imports and imported M3U documents are supported.
- Authorized provider-issued DRM licence configuration for Media3 is not implemented. Protected/encrypted feeds remain unplayable; the app does not bypass DRM.
- The app does not have a reliable authoritative regional-rights database or complete region-specific VOD availability mapping. A country label or successful HTTP probe is not proof of territorial rights.
- The full Official-free / Community-unverified / Paid-pending / Playable-with-entitlement / App-link / Region-limited / Offline taxonomy is only partially populated from current evidence. It must not invent a broadcaster entitlement or an official deep link.
- Universal VOD search fans out across Cinemeta and enabled manifest-configured addons, with bounded parallel requests, per-source cooldown/retry, cross-source deduplication and source attribution. This is metadata discovery only; it does not establish a playable stream, subscription entitlement, copyright, territorial rights or complete worldwide coverage.
- Real-feed coverage, provider-country rights and official provider app/site fallbacks still require acceptance work.
- The physical Android phone and Android TV acceptance tests have not been run by CI. Emulator integration cannot replace real-device acceptance.

## Mandatory release gates

A release can be considered only after all of the following are evidenced on the exact final source HEAD:

1. Flutter formatting, analyzer, Dart unit/widget tests, Python sanitizer tests and native JVM tests pass.
2. Release APK builds with the configured signing key, certificate fingerprint is verified, APK is installed and launches on emulator.
3. Seeded-torrent/Media3 emulator tests pass, including first frame, sustained playback, seek and cleanup.
4. Real public catalogue/feed checks pass, with provenance, metadata and declared EPG behaviour verified.
5. Paid subscription tests use only the owner's own provider-issued subscription; provider authentication, returned stream validity and permitted playback are independently verified.
6. Physical Android acceptance: first frame, sustained playback, seek, exit/cleanup, background/resume.
7. Physical Android TV acceptance: OSD hide/reveal, OK/play/pause, D-pad seek, player Back to source list, tab Back history and root exit confirmation.

Do not mark the PR ready or publish a release until every gate above is complete. No raw handset logs, GitHub tokens, shared premium credentials, pirate playlists, DRM bypasses, region bypasses, proxies or fabricated channel entries are allowed.
