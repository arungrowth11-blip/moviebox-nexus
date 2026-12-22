# ASTRA Project Rules — moviebox-nexus
- Stack: Flutter/Dart UI + Android/Kotlin native torrent engine (FrostWire/jlibtorrent) + Media3/ExoPlayer.
- Top-level entries: README.md, SOURCE_NOTES.md, android, lib, pubspec.yaml, test
- Architecture Rules: Preserve HTTP 206 range gating, bounded pre-header wait (`HttpPieceWaiter`), and GitHub Actions CI isolation.
- Build Environment: VPS does NOT build Android APKs locally; CI on GitHub Actions compiles and tests builds.
- Verify: Check Dart/Kotlin syntax, brace/generic balance, and targeted unit tests if available; never strip `< >` generics or leave placeholder stubs.
