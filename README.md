# JellyChartKit

`JellyChartKit` is the MIT-licensed shared Swift package and cross-platform protocol specification powering **Jelly** (iPadOS/iOS and future Android chord chart companion) and **PeanutButter** (macOS multitrack workstation).

Keeping `JellyChartKit` under the MIT License allows both GPL-3.0 `PeanutButter` and App Store / Play Store distributions of `Jelly` to share the exact same chart models, parsers, musical transposition engine, and live sync protocol types.

## Contents

- **Models:** `MusicalKey`, `ParsedChord`, `ChordFormatter` (chromatic transposition, Capo shapes, Nashville Number System), `SongChart`, `ChartSection`, `ChartLine`, and deterministic SHA-256 revision hashing.
- **Parsers & Mapping:**
  - `ChordProParser` & `ChordProSerializer` (`.cho` / `.chordpro` / `.pro`)
  - `PlainTextChartParser` (chords-over-lyrics paste with column-aligned merging)
  - `SectionMapper` (binds PeanutButter arrangement sections like `Chorus 1`, `Chorus 2`, `Bridge (Down)` to canonical chart sections)
- **Sync Protocol (`v1`):**
  - `ChartSyncEvent`, `ChartClientHello`, `ChartServerWelcome`, `ChartSetlistResponse`, `JellySetlistBundle`
  - Full cross-platform wire specification: [Protocol/JELLY_SYNC_V1.md](Protocol/JELLY_SYNC_V1.md)
  - Golden test fixtures for Swift and future Kotlin clients: [Tests/JellyChartKitTests/Fixtures/](Tests/JellyChartKitTests/Fixtures/)

## Requirements

- Swift 5.10+
- macOS 14.0+ / iOS 17.0+
- Zero third-party dependencies (`Foundation` and `CryptoKit` only)

## Running Tests

```bash
swift test
```
