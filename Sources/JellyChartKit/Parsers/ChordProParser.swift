import Foundation

/// Parses ChordPro (`.cho`, `.chopro`, `.chordpro`, `.pro`) documents into `SongChart`.
public enum ChordProParser {
    public static func parse(
        _ text: String,
        defaultTitle: String = "",
        defaultKey: String = "C"
    ) -> SongChart {
        var title = defaultTitle
        var artist = ""
        var baseKey = defaultKey

        var sections: [ChartSection] = []
        var currentSectionName: String?
        var currentLines: [ChartLine] = []

        func flushSection() {
            let trimmedLines = trimLeadingTrailingEmptyLines(currentLines)
            guard !trimmedLines.isEmpty || currentSectionName != nil else {
                currentLines = []
                return
            }
            // Avoid emitting an empty unnamed preamble section
            if currentSectionName == nil && trimmedLines.isEmpty {
                currentLines = []
                return
            }
            let name = currentSectionName ?? "Verse 1"
            sections.append(ChartSection(name: name, lines: trimmedLines))
            currentSectionName = nil
            currentLines = []
        }

        let rawLines = text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")

        for rawLine in rawLines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)

            // 1. ChordPro directive `{...}`
            if trimmed.hasPrefix("{"), trimmed.hasSuffix("}"), trimmed.count >= 2 {
                let inner = String(trimmed.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                let (directive, value) = splitDirective(inner)
                let lowerDir = directive.lowercased()

                switch lowerDir {
                case "title", "t":
                    if !value.isEmpty { title = value }
                case "artist":
                    if !value.isEmpty { artist = value }
                case "subtitle", "st":
                    if artist.isEmpty, !value.isEmpty { artist = value }
                case "key":
                    if let parsedKey = MusicalKey(parsing: value) {
                        baseKey = parsedKey.displayName
                    } else if !value.isEmpty {
                        baseKey = value
                    }
                case "tempo", "bpm", "time", "capo":
                    break
                case "soc", "start_of_chorus":
                    flushSection()
                    currentSectionName = value.isEmpty ? "Chorus" : value
                case "sov", "start_of_verse":
                    flushSection()
                    currentSectionName = value.isEmpty ? "Verse" : value
                case "sob", "start_of_bridge":
                    flushSection()
                    currentSectionName = value.isEmpty ? "Bridge" : value
                case "eoc", "end_of_chorus", "eov", "end_of_verse", "eob", "end_of_bridge":
                    flushSection()
                case "c", "comment", "comment_italic", "ci", "comment_box", "cb":
                    if !value.isEmpty {
                        if SectionAbbreviation.looksLikeSectionHeader(value) {
                            flushSection()
                            currentSectionName = SectionAbbreviation.cleanHeaderName(value)
                        } else {
                            currentLines.append(ChartLine(kind: .comment, segments: [ChordLyricSegment(lyric: value)]))
                        }
                    }
                default:
                    break
                }
                continue
            }

            // 2. Empty line
            if trimmed.isEmpty {
                if !currentLines.isEmpty {
                    currentLines.append(ChartLine(kind: .empty))
                }
                continue
            }

            // 3. Standalone bracketed section header like `[Verse 1]` or `[Chorus]`
            if trimmed.hasPrefix("["), trimmed.hasSuffix("]"), !trimmed.dropFirst().dropLast().contains("[") {
                let inside = String(trimmed.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                if ChordParser.parse(inside) == nil, SectionAbbreviation.looksLikeSectionHeader(inside) {
                    flushSection()
                    currentSectionName = SectionAbbreviation.cleanHeaderName(inside)
                    continue
                }
            }

            // 4. Standalone SongSelect / CCLI footer metadata lines (outside `[...]` chords)
            if isFooterMetadataLine(trimmed) {
                continue
            }

            // 5. Content line with inline `[Chord]` tokens
            let parsedLine = parseInlineLine(rawLine)
            currentLines.append(parsedLine)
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

    private static func splitDirective(_ inner: String) -> (String, String) {
        if let colon = inner.firstIndex(of: ":") {
            let key = String(inner[..<colon]).trimmingCharacters(in: .whitespaces)
            let val = String(inner[inner.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
            return (key, val)
        }
        return (inner.trimmingCharacters(in: .whitespaces), "")
    }

    static func parseInlineLine(_ line: String) -> ChartLine {
        var segments: [ChordLyricSegment] = []
        var idx = line.startIndex
        var pendingChord: String?
        var hasAnyChord = false
        var hasNonWhitespaceLyric = false

        while idx < line.endIndex {
            if line[idx] == "[" {
                if let closeIdx = line[idx...].firstIndex(of: "]") {
                    let chordStart = line.index(after: idx)
                    let chordText = String(line[chordStart..<closeIdx]).trimmingCharacters(in: .whitespaces)
                    if let pending = pendingChord {
                        segments.append(ChordLyricSegment(chord: pending, lyric: ""))
                    }
                    pendingChord = chordText.isEmpty ? nil : chordText
                    if pendingChord != nil { hasAnyChord = true }
                    idx = line.index(after: closeIdx)
                } else {
                    // Unclosed '[' (e.g. while the user is mid-keystroke typing "[G"):
                    // treat the rest of the line as plain lyric text so idx always advances.
                    let rest = String(line[idx...])
                    if !rest.trimmingCharacters(in: .whitespaces).isEmpty {
                        hasNonWhitespaceLyric = true
                    }
                    segments.append(ChordLyricSegment(chord: pendingChord, lyric: rest))
                    pendingChord = nil
                    break
                }
            } else {
                let nextBracket = line[idx...].firstIndex(of: "[") ?? line.endIndex
                let lyricSlice = String(line[idx..<nextBracket])
                if !lyricSlice.trimmingCharacters(in: .whitespaces).isEmpty {
                    hasNonWhitespaceLyric = true
                }
                segments.append(ChordLyricSegment(chord: pendingChord, lyric: lyricSlice))
                pendingChord = nil
                idx = nextBracket
            }
        }

        if let pending = pendingChord {
            segments.append(ChordLyricSegment(chord: pending, lyric: ""))
        }

        if !hasAnyChord {
            return ChartLine(kind: .lyricsOnly, segments: [ChordLyricSegment(lyric: line)])
        }
        if hasNonWhitespaceLyric {
            return ChartLine(kind: .lyricAndChords, segments: segments)
        }
        return ChartLine(kind: .chordsOnly, segments: segments)
    }

    private static func isFooterMetadataLine(_ trimmed: String) -> Bool {
        guard !trimmed.contains("[") else { return false }
        let lower = trimmed.lowercased()
        if lower.hasPrefix("ccli song #") || lower.hasPrefix("ccli license #") {
            return true
        }
        if lower.hasPrefix("for use solely with the songselect") || lower.contains("all rights reserved. www.ccli.com") {
            return true
        }
        if lower.hasPrefix("©") || lower.hasPrefix("(c)") {
            return true
        }
        return false
    }

    private static func trimLeadingTrailingEmptyLines(_ lines: [ChartLine]) -> [ChartLine] {
        var result = lines
        while result.first?.kind == .empty {
            result.removeFirst()
        }
        while result.last?.kind == .empty {
            result.removeLast()
        }
        return result
    }
}

/// Serializes a `SongChart` back into ChordPro text.
public enum ChordProSerializer {
    public static func serialize(_ chart: SongChart) -> String {
        var out: [String] = []
        if !chart.title.isEmpty {
            out.append("{title: \(chart.title)}")
        }
        if !chart.artist.isEmpty {
            out.append("{artist: \(chart.artist)}")
        }
        if !chart.baseKey.isEmpty {
            out.append("{key: \(chart.baseKey)}")
        }
        if !out.isEmpty {
            out.append("")
        }

        for (index, section) in chart.sections.enumerated() {
            out.append("{comment: \(section.name)}")
            for line in section.lines {
                switch line.kind {
                case .empty:
                    out.append("")
                case .comment:
                    out.append("{comment: \(line.plainLyrics)}")
                case .lyricsOnly:
                    out.append(line.plainLyrics)
                case .chordsOnly, .lyricAndChords:
                    var rendered = ""
                    for seg in line.segments {
                        if let chord = seg.chord, !chord.isEmpty {
                            rendered += "[\(chord)]"
                        }
                        rendered += seg.lyric
                    }
                    out.append(rendered)
                }
            }
            if index < chart.sections.count - 1 {
                out.append("")
            }
        }

        return out.joined(separator: "\n")
    }
}
