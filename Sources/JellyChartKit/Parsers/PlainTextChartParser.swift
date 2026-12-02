import Foundation

/// Parses plain-text chords-over-lyrics charts (such as copy-pasted web or Planning Center charts) into `SongChart`.
public enum PlainTextChartParser {
    public static func parse(
        _ text: String,
        defaultTitle: String = "",
        defaultKey: String = "C"
    ) -> SongChart {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let rawLines = normalized.components(separatedBy: "\n")

        var title = defaultTitle
        var artist = ""
        var baseKey = defaultKey

        var sections: [ChartSection] = []
        var currentSectionName: String?
        var currentLines: [ChartLine] = []

        func flushSection() {
            var trimmed = currentLines
            while trimmed.first?.kind == .empty { trimmed.removeFirst() }
            while trimmed.last?.kind == .empty { trimmed.removeLast() }
            guard !trimmed.isEmpty || currentSectionName != nil else {
                currentLines = []
                return
            }
            let name = currentSectionName ?? "Verse 1"
            sections.append(ChartSection(name: name, lines: trimmed))
            currentSectionName = nil
            currentLines = []
        }

        var i = 0
        while i < rawLines.count {
            let line = rawLines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // 1. Blank line
            if trimmed.isEmpty {
                if !currentLines.isEmpty {
                    currentLines.append(ChartLine(kind: .empty))
                }
                i += 1
                continue
            }

            // 2. Optional metadata header lines at the top of plain-text charts (`Key: G`, `Title: ...`)
            if sections.isEmpty && currentSectionName == nil && currentLines.isEmpty {
                if let (metaKey, metaVal) = parseMetadataLine(trimmed) {
                    switch metaKey {
                    case "title":
                        if !metaVal.isEmpty { title = metaVal }
                    case "artist":
                        if !metaVal.isEmpty { artist = metaVal }
                    case "key":
                        if let parsed = MusicalKey(parsing: metaVal) {
                            baseKey = parsed.displayName
                        } else if !metaVal.isEmpty {
                            baseKey = metaVal
                        }
                    default:
                        break
                    }
                    i += 1
                    continue
                }
            }

            // 3. Section header (`[Chorus]`, `Verse 1:`, `BRIDGE`, etc.)
            if !isChordOnlyLine(line), SectionAbbreviation.looksLikeSectionHeader(trimmed) {
                flushSection()
                currentSectionName = SectionAbbreviation.cleanHeaderName(trimmed)
                i += 1
                continue
            }

            // 4. Chord-only line (optionally paired with the immediately following lyric line)
            if isChordOnlyLine(line) {
                let chordPositions = extractChordPositions(from: line)
                if i + 1 < rawLines.count {
                    let nextLine = rawLines[i + 1]
                    let nextTrimmed = nextLine.trimmingCharacters(in: .whitespaces)
                    if !nextTrimmed.isEmpty,
                       !isChordOnlyLine(nextLine),
                       !SectionAbbreviation.looksLikeSectionHeader(nextTrimmed) {
                        let merged = mergeChords(chordPositions, overLyrics: nextLine)
                        currentLines.append(ChartLine(kind: .lyricAndChords, segments: merged))
                        i += 2
                        continue
                    }
                }
                let chordOnlySegments = chordPositions.map { ChordLyricSegment(chord: $0.chord, lyric: " ") }
                currentLines.append(ChartLine(kind: .chordsOnly, segments: chordOnlySegments))
                i += 1
                continue
            }

            // 5. Plain lyric line
            currentLines.append(ChartLine(kind: .lyricsOnly, segments: [ChordLyricSegment(lyric: line)]))
            i += 1
        }

        flushSection()

        return SongChart(
            title: title,
            artist: artist,
            baseKey: baseKey,
            sourceFormat: .structured,
            sections: sections
        )
    }

    private static func parseMetadataLine(_ trimmed: String) -> (String, String)? {
        guard let colon = trimmed.firstIndex(of: ":") else { return nil }
        let key = String(trimmed[..<colon]).trimmingCharacters(in: .whitespaces).lowercased()
        let val = String(trimmed[trimmed.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        guard ["title", "artist", "key"].contains(key), !val.isEmpty else { return nil }
        return (key, val)
    }

    /// Returns `true` when every non-separator token on the line is a valid chord symbol.
    public static func isChordOnlyLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return false }

        let tokens = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        var chordCount = 0

        for token in tokens {
            let cleaned = token.trimmingCharacters(in: CharacterSet(charactersIn: "|/\\[]()."))
            if cleaned.isEmpty { continue }
            let upper = cleaned.uppercased()
            if upper == "N.C." || upper == "NC" || upper == "X" || upper == "%" {
                chordCount += 1
                continue
            }
            if isRepeatMarker(upper) {
                continue
            }
            guard ChordParser.parse(cleaned) != nil else {
                return false
            }
            chordCount += 1
        }

        return chordCount > 0
    }

    private static func isRepeatMarker(_ upperToken: String) -> Bool {
        if upperToken.hasPrefix("X"), upperToken.dropFirst().allSatisfy(\.isNumber) { return true }
        if upperToken.hasSuffix("X"), upperToken.dropLast().allSatisfy(\.isNumber) { return true }
        return false
    }

    private static func extractChordPositions(from line: String) -> [(column: Int, chord: String)] {
        var result: [(Int, String)] = []
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            if chars[i].isWhitespace {
                i += 1
                continue
            }
            let start = i
            while i < chars.count && !chars[i].isWhitespace {
                i += 1
            }
            let rawToken = String(chars[start..<i])
            let cleaned = rawToken.trimmingCharacters(in: CharacterSet(charactersIn: "|[]()"))
            if !cleaned.isEmpty, ChordParser.parse(cleaned) != nil || cleaned.uppercased() == "N.C." || cleaned.uppercased() == "NC" {
                result.append((start, cleaned))
            }
        }
        return result
    }

    private static func mergeChords(
        _ chords: [(column: Int, chord: String)],
        overLyrics lyrics: String
    ) -> [ChordLyricSegment] {
        guard !chords.isEmpty else {
            return [ChordLyricSegment(lyric: lyrics)]
        }

        let lyricChars = Array(lyrics)
        var segments: [ChordLyricSegment] = []

        // Leading lyrics before the first chord column
        let firstCol = min(chords[0].column, lyricChars.count)
        if firstCol > 0 {
            segments.append(ChordLyricSegment(chord: nil, lyric: String(lyricChars[0..<firstCol])))
        }

        for idx in 0..<chords.count {
            let startCol = chords[idx].column
            let endCol = (idx + 1 < chords.count) ? chords[idx + 1].column : lyricChars.count

            let slice: String
            if startCol < lyricChars.count {
                let clampedEnd = min(max(startCol, endCol), lyricChars.count)
                slice = String(lyricChars[startCol..<clampedEnd])
            } else {
                slice = (idx + 1 < chords.count) ? " " : ""
            }

            segments.append(ChordLyricSegment(chord: chords[idx].chord, lyric: slice))
        }

        return segments
    }
}
