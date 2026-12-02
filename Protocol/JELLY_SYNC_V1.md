# Jelly Sync Protocol Specification (`v1`)

This document defines the cross-platform data formats, LAN discovery, HTTP endpoints, and WebSocket event protocol used between **PeanutButter** (macOS host) and **Jelly** (iPadOS/iOS and Android clients).

---

## 1. File Formats

### 1.1 `.jellychart` (`SongChart`, `schemaVersion = 1`)
UTF-8 JSON representing a single song's chart, either structured (chords/lyrics) or PDF-backed.

```json
{
  "schemaVersion": 1,
  "id": "6F9619FF-8B86-D011-B42D-00C04FC964FF",
  "title": "Amazing Grace",
  "artist": "John Newton",
  "baseKey": "G",
  "sourceFormat": "structured",
  "sections": [
    {
      "id": "11111111-1111-1111-1111-111111111111",
      "name": "Verse 1",
      "abbreviation": "V1",
      "lines": [
        {
          "kind": "lyricAndChords",
          "segments": [
            { "chord": "G", "lyric": "Amazing " },
            { "chord": "G/B", "lyric": "grace how " },
            { "chord": "C", "lyric": "sweet the " },
            { "chord": "G", "lyric": "sound" }
          ]
        }
      ]
    }
  ],
  "sectionBindings": [
    {
      "arrangementSectionId": "22222222-2222-2222-2222-222222222222",
      "arrangementSectionName": "Verse 1",
      "chartSectionId": "11111111-1111-1111-1111-111111111111"
    }
  ],
  "pdfFilename": null,
  "pdfSectionAnchors": [],
  "revisionHash": "sha256-hex..."
}
```

- `sourceFormat`: `"structured"` | `"pdf"`
- `lines[].kind`: `"lyricAndChords"` | `"chordsOnly"` | `"lyricsOnly"` | `"comment"` | `"empty"`
- `pdfSectionAnchors`: array of `{ "chartSectionId": UUID, "pageIndex": Int, "normalizedY": Double }` (where `normalizedY` is `0.0...1.0` from the top of the page).
- `revisionHash`: lowercase hex SHA-256 over the canonical chart payload (`title`, `artist`, `baseKey`, `sourceFormat`, `sections`, `sectionBindings`, `pdfFilename`, `pdfSectionAnchors`).

### 1.2 `.jellyset` (`JellySetlistBundle`, `schemaVersion = 1`)
Lightweight BYOC (Bring Your Own Cloud) setlist bundle written alongside cloud setlists for offline home rehearsal:

```json
{
  "schemaVersion": 1,
  "setlistId": "UUID",
  "setlistName": "Sunday Morning",
  "exportedAt": "2026-12-01T12:00:00Z",
  "songs": [
    {
      "songId": "UUID",
      "sourceSongId": "UUID",
      "title": "Amazing Grace",
      "artist": "John Newton",
      "bpm": 72.0,
      "originalKey": "G",
      "effectiveKey": "A",
      "transposeSemitones": 2,
      "timeSignatureNumerator": 4,
      "timeSignatureDenominator": 4,
      "sections": [],
      "directionalCues": [],
      "chartRevisionHash": "sha256-hex..."
    }
  ],
  "charts": {
    "UUID-STRING": { "...SongChart..." : "..." }
  }
}
```

---

## 2. Bonjour Discovery

PeanutButter advertises on local Wi-Fi using Bonjour service type `_peanutbutter._tcp` (domain `local.`).

### TXT Record Keys
| Key | Example | Description |
|---|---|---|
| `proto` | `1` | Jelly Sync protocol version (`ChartSyncProtocolVersion`) |
| `charts` | `1` | `"1"` when Charts Sync is enabled |
| `deviceNickname` | `FOH MacBook Pro` | Human-readable host name shown in Jelly |
| `peerUUID` | `A1B2C3D4-...` | Stable host instance UUID |
| `chartsAuth` | `0` or `1` | `"1"` if a Band/Charts passcode is required |

- iPadOS/iOS clients discover via `Network.NWBrowser`.
- Android clients discover via `android.net.nsd.NsdManager`.

---

## 3. HTTP Endpoints

All HTTP responses are UTF-8 JSON (`application/json; charset=utf-8`), except PDF binary responses (`application/pdf`).
If `chartsAuth=1`, requests must include header `X-Charts-Passcode: <passcode>`.

### 3.1 `GET /api/charts/setlist`
Returns `ChartSetlistResponse`:
- `protocolVersion`: `Int` (`1`)
- `setlistId`: `UUID`
- `setlistName`: `String`
- `activeSongIndex`: `Int`
- `songs`: `[ChartSetlistSongSummary]`
  - `songId`, `sourceSongId`, `title`, `artist`, `bpm`, `originalKey`, `effectiveKey`, `transposeSemitones`, `timeSignatureNumerator`, `timeSignatureDenominator`
  - `sections`: `[ArrangementSectionRef]` (`id`, `name`, `abbreviation`, `colorHex`, `startTime`, `endTime`)
  - `directionalCues`: `[DirectionalCueSummary]` (`id`, `time`, `label`, `sectionId`)
  - `chartRevisionHash`: `String?` (nil if the song has no chart yet)
  - `hasPdf`: `Bool`

### 3.2 `GET /api/charts/song/{songId}`
Returns the full `SongChart` JSON for `songId` (404 if the song has no chart).
Clients cache charts by `(songId, chartRevisionHash)` and only re-fetch when `chartRevisionHash` changes.

### 3.3 `GET /api/charts/song/{songId}/pdf`
Returns raw PDF bytes (`application/pdf`) when `sourceFormat == "pdf"` (404 if absent).

---

## 4. WebSocket Live Sync (`charts` Role)

### 4.1 Connection & Handshake
1. Client opens WebSocket to `ws://<host>:<port>/ws` (or root upgrade path).
2. Client immediately sends `ChartClientHello`:
   ```json
   {
     "type": "hello",
     "role": "charts",
     "deviceName": "Sam's iPad",
     "protocolVersion": 1,
     "passcode": null
   }
   ```
3. Server responds with one of:
   - `welcome`:
     ```json
     {
       "type": "welcome",
       "protocolVersion": 1,
       "hostName": "FOH MacBook Pro",
       "peerUUID": "A1B2C3D4-...",
       "setlistId": "UUID",
       "activeSongIndex": 0
     }
     ```
   - `authRequired` (if `chartsAuth=1` and `passcode` was omitted):
     `{ "type": "authRequired" }`
   - `authFailed` (wrong passcode or rate-limited):
     `{ "type": "authFailed", "locked": false }`

### 4.2 Read-Only & Low-Bandwidth Guarantees
When a WebSocket client registers with `role: "charts"`:
- Server **never** sends 18 Hz VU meter packets (`meters`) or mixer track/bus payloads.
- Server **rejects/ignores** all transport, mixer, and pad mutation commands from that socket.

### 4.3 Event-Driven `ChartSyncEvent` Messages
All server-to-client sync messages are flat JSON objects discriminated by `"type"`:

| `type` | Payload Fields | Trigger |
|---|---|---|
| `setlistUpdated` | `setlistId`, `setlistName`, `activeSongIndex` | Setlist loaded, reordered, or edited; client re-fetches `/api/charts/setlist` |
| `songChanged` | `songIndex`, `songId`, `sourceSongId`, `title`, `effectiveKey`, `originalKey`, `transposeSemitones`, `bpm`, `timeSignatureNumerator`, `timeSignatureDenominator`, `chartRevisionHash` | Active song switched in PeanutButter |
| `sectionStarted` | `songId`, `sectionId`, `sectionIndex`, `sectionName`, `startTime` | Playhead enters a section |
| `sectionNext` | `songId`, `sectionId`, `sectionIndex`, `sectionName` | Normal linear next-section lookahead |
| `sectionEnqueued` | `songId`, `sectionId`, `sectionIndex`, `sectionName` | MD queued an amber section jump (`sectionId` is `null` if cleared) |
| `loopChanged` | `songId`, `isLoopActive`, `loopMode`, `loopedSectionId` | Single/Infinite loop toggled or changed |
| `keyChanged` | `songId`, `originalKey`, `effectiveKey`, `transposeSemitones` | Song transposition changed live |
| `tempoChanged` | `songId`, `bpm`, `timeSignatureNumerator`, `timeSignatureDenominator` | Song tempo or time signature changed |
| `directionalCueFired` | `songId`, `cueId`, `label`, `sectionId` | Guide directional cue triggered (*Build*, *All In*, *Hits*, etc.) |
| `transportTick` | `songId`, `isPlaying`, `currentTime`, `bar`, `beat`, `hostTimestamp` | Low-rate (~1 Hz while playing, plus Play/Pause/Seek) position sync |
| `heartbeat` | `hostTimestamp` | Keepalive (~5 s when idle) |
