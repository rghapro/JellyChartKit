import Foundation

/// How chords are rendered on a musician's chart.
public enum ChordNotationMode: String, Codable, Sendable, CaseIterable, Hashable {
    case chords
    case nashvilleNumbers
}

/// Which layers of a structured chart are visible.
public enum ChartDisplayMode: String, Codable, Sendable, CaseIterable, Hashable {
    case chordsAndLyrics
    case chordsOnly
    case lyricsOnly
}

/// Structural representation of a parsed chord symbol (e.g. `F#m7/C#`).
public struct ParsedChord: Equatable, Hashable, Sendable, Codable {
    public let root: NotePitch
    public let quality: String
    public let bass: NotePitch?
    public let originalText: String

    public init(root: NotePitch, quality: String = "", bass: NotePitch? = nil, originalText: String? = nil) {
        self.root = root
        self.quality = quality
        self.bass = bass
        if let originalText {
            self.originalText = originalText
        } else {
            let rootStr = root.name(preferFlats: false)
            let bassStr = bass.map { "/\($0.name(preferFlats: false))" } ?? ""
            self.originalText = "\(rootStr)\(quality)\(bassStr)"
        }
    }
}

/// Parses chord symbols while rejecting ordinary prose words.
public enum ChordParser {
    private static let qualityKeywords = ["maj", "min", "dim", "aug", "sus", "add", "dom", "no"]

    public static func parse(_ raw: String) -> ParsedChord? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let slashParts = trimmed.split(separator: "/", omittingEmptySubsequences: false)
        guard slashParts.count <= 2 else { return nil }

        let mainPart = String(slashParts[0])
        guard !mainPart.isEmpty else { return nil }

        var bassPitch: NotePitch?
        if slashParts.count == 2 {
            let bassStr = String(slashParts[1])
            guard let parsedBass = NotePitch.parse(bassStr) else { return nil }
            bassPitch = parsedBass.pitch
        }

        // Root is 1 or 2 chars: A..G + optional #/b/♯/♭
        guard let firstChar = mainPart.first, ("A"..."G").contains(firstChar) else {
            return nil
        }

        var rootLen = 1
        let afterFirst = mainPart.dropFirst()
        if let second = afterFirst.first, ["#", "b", "♯", "♭"].contains(second) {
            rootLen = 2
        }

        let rootToken = String(mainPart.prefix(rootLen))
        guard let parsedRoot = NotePitch.parse(rootToken) else { return nil }

        let quality = String(mainPart.dropFirst(rootLen))
        guard isValidQuality(quality) else { return nil }

        return ParsedChord(root: parsedRoot.pitch, quality: quality, bass: bassPitch, originalText: trimmed)
    }

    private static func isValidQuality(_ quality: String) -> Bool {
        if quality.isEmpty { return true }

        // Scan quality left-to-right consuming recognized chord tokens
        var idx = quality.startIndex
        while idx < quality.endIndex {
            let remaining = String(quality[idx...])
            let lowerRemaining = remaining.lowercased()

            var matched = false
            for kw in qualityKeywords {
                if lowerRemaining.hasPrefix(kw) {
                    idx = quality.index(idx, offsetBy: kw.count)
                    matched = true
                    break
                }
            }
            if matched { continue }

            let ch = quality[idx]
            if ch.isNumber || ["m", "M", "#", "b", "♯", "♭", "+", "-", "°", "ø", "(", ")", " "].contains(ch) {
                idx = quality.index(after: idx)
                continue
            }

            return false
        }
        return true
    }
}

/// Structured formatted chord for rich UI rendering (e.g., superscripted Nashville extensions).
public struct FormattedChord: Equatable, Hashable, Sendable {
    public let root: String
    public let quality: String
    public let bass: String?
    public let isNashville: Bool

    public init(root: String, quality: String = "", bass: String? = nil, isNashville: Bool = false) {
        self.root = root
        self.quality = quality
        self.bass = bass
        self.isNashville = isNashville
    }

    /// Baseline portion of quality in Nashville mode (`"m"` stays on the baseline; extensions superscript).
    public var nashvilleBaselineQuality: String {
        guard isNashville else { return quality }
        if quality == "m" { return "m" }
        if quality == "maj" { return "maj" }
        let lower = quality.lowercased()
        if quality.hasPrefix("m") && !lower.hasPrefix("maj") && !lower.hasPrefix("min") {
            return "m"
        }
        return ""
    }

    /// Superscripted extension/quality portion in Nashville mode (e.g. `"7"`, `"2"`, `"sus4"`, `"maj7"`).
    public var nashvilleSuperscriptQuality: String {
        guard isNashville else { return "" }
        let base = nashvilleBaselineQuality
        return String(quality.dropFirst(base.count))
    }

    public var plainText: String {
        let bassPart = bass.map { "/\($0)" } ?? ""
        return "\(root)\(quality)\(bassPart)"
    }
}

/// Formats parsed chords for target key, capo position, and notation mode (Chords vs Nashville Numbers).
public enum ChordFormatter {
    private static let majorScaleDegrees: [Int: String] = [
        0: "1",
        1: "b2",
        2: "2",
        3: "b3",
        4: "3",
        5: "4",
        6: "#4",
        7: "5",
        8: "b6",
        9: "6",
        10: "b7",
        11: "7"
    ]

    private static let minorScaleDegrees: [Int: String] = [
        0: "1",
        1: "b2",
        2: "2",
        3: "3",
        4: "#3",
        5: "4",
        6: "#4",
        7: "5",
        8: "6",
        9: "#6",
        10: "7",
        11: "#7"
    ]

    private static let majorKeyMinorDegrees: Set<String> = ["2", "3", "6"]
    private static let minorKeyMinorDegrees: Set<String> = ["1", "4", "5"]

    public static func formatParts(
        _ chord: ParsedChord,
        fromKey: MusicalKey,
        toKey: MusicalKey,
        capo: Int = 0,
        notation: ChordNotationMode = .chords,
        accidentalPreference: AccidentalPreference = .auto
    ) -> FormattedChord {
        switch notation {
        case .nashvilleNumbers:
            // Nashville Numbers are relative to the song's harmonic key (transposition- & capo-invariant).
            let table = fromKey.isMinor ? minorScaleDegrees : majorScaleDegrees
            let rootDegree = table[fromKey.root.semitones(to: chord.root)] ?? "1"
            let bassDegree = chord.bass.map { bass in
                table[fromKey.root.semitones(to: bass)] ?? "1"
            }
            let minorDegrees = fromKey.isMinor ? minorKeyMinorDegrees : majorKeyMinorDegrees
            let effectiveQuality = (chord.quality.isEmpty && minorDegrees.contains(rootDegree))
                ? "maj"
                : chord.quality
            return FormattedChord(
                root: rootDegree,
                quality: effectiveQuality,
                bass: bassDegree,
                isNashville: true
            )

        case .chords:
            let shift = fromKey.semitones(to: toKey) - capo
            let effectiveDisplayKey = toKey.transposed(bySemitones: -capo)
            let preferFlats: Bool
            switch accidentalPreference {
            case .flats:
                preferFlats = true
            case .sharps:
                preferFlats = false
            case .auto:
                preferFlats = effectiveDisplayKey.shouldUseFlats
            }

            let newRoot = chord.root.transposed(by: shift).name(preferFlats: preferFlats)
            let newBass = chord.bass.map { $0.transposed(by: shift).name(preferFlats: preferFlats) }
            return FormattedChord(
                root: newRoot,
                quality: chord.quality,
                bass: newBass,
                isNashville: false
            )
        }
    }

    public static func formatTokenParts(
        _ rawChord: String,
        fromKey: MusicalKey,
        toKey: MusicalKey,
        capo: Int = 0,
        notation: ChordNotationMode = .chords,
        accidentalPreference: AccidentalPreference = .auto
    ) -> FormattedChord? {
        guard let parsed = ChordParser.parse(rawChord) else {
            return nil
        }
        return formatParts(
            parsed,
            fromKey: fromKey,
            toKey: toKey,
            capo: capo,
            notation: notation,
            accidentalPreference: accidentalPreference
        )
    }

    public static func format(
        _ chord: ParsedChord,
        fromKey: MusicalKey,
        toKey: MusicalKey,
        capo: Int = 0,
        notation: ChordNotationMode = .chords,
        accidentalPreference: AccidentalPreference = .auto
    ) -> String {
        formatParts(
            chord,
            fromKey: fromKey,
            toKey: toKey,
            capo: capo,
            notation: notation,
            accidentalPreference: accidentalPreference
        ).plainText
    }

    public static func formatToken(
        _ rawChord: String,
        fromKey: MusicalKey,
        toKey: MusicalKey,
        capo: Int = 0,
        notation: ChordNotationMode = .chords,
        accidentalPreference: AccidentalPreference = .auto
    ) -> String {
        guard let parsed = ChordParser.parse(rawChord) else {
            return rawChord
        }
        return format(
            parsed,
            fromKey: fromKey,
            toKey: toKey,
            capo: capo,
            notation: notation,
            accidentalPreference: accidentalPreference
        )
    }
}
