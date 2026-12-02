import Foundation

/// Preferred spelling for chromatic pitches when transposing or displaying chords.
public enum AccidentalPreference: String, Codable, Sendable, CaseIterable, Hashable {
    case auto
    case flats
    case sharps
}

/// Chromatic pitch class normalized to `0...11` (`C = 0` through `B = 11`).
public struct NotePitch: RawRepresentable, Hashable, Sendable, Codable {
    public let rawValue: Int

    public init(rawValue: Int) {
        let mod = rawValue % 12
        self.rawValue = mod < 0 ? mod + 12 : mod
    }

    public init(_ semitone: Int) {
        self.init(rawValue: semitone)
    }

    public static let c = NotePitch(0)
    public static let cSharp = NotePitch(1)
    public static let d = NotePitch(2)
    public static let eFlat = NotePitch(3)
    public static let e = NotePitch(4)
    public static let f = NotePitch(5)
    public static let fSharp = NotePitch(6)
    public static let g = NotePitch(7)
    public static let aFlat = NotePitch(8)
    public static let a = NotePitch(9)
    public static let bFlat = NotePitch(10)
    public static let b = NotePitch(11)

    public static let flatNames = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]
    public static let sharpNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    public func transposed(by semitones: Int) -> NotePitch {
        NotePitch(rawValue + semitones)
    }

    /// Shortest upward chromatic distance in `0...11` semitones to `other`.
    public func semitones(to other: NotePitch) -> Int {
        let diff = (other.rawValue - rawValue) % 12
        return diff < 0 ? diff + 12 : diff
    }

    public func name(preferFlats: Bool) -> String {
        preferFlats ? Self.flatNames[rawValue] : Self.sharpNames[rawValue]
    }

    /// Parses a note root token (`"C"`, `"F#"`, `"Bb"`, `"E♭"`, `"C♯"`).
    public static func parse(_ token: String) -> (pitch: NotePitch, hadFlat: Bool, hadSharp: Bool)? {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return nil }

        let base: Int
        switch first {
        case "C": base = 0
        case "D": base = 2
        case "E": base = 4
        case "F": base = 5
        case "G": base = 7
        case "A": base = 9
        case "B": base = 11
        default: return nil
        }

        let rest = trimmed.dropFirst()
        if rest.isEmpty {
            return (NotePitch(base), false, false)
        }
        switch rest {
        case "#", "♯":
            return (NotePitch(base + 1), false, true)
        case "b", "♭":
            return (NotePitch(base - 1), true, false)
        default:
            return nil
        }
    }
}

/// A parsed musical key (root pitch, major/minor mode, and accidental preference).
public struct MusicalKey: Hashable, Sendable, Codable {
    public var root: NotePitch
    public var isMinor: Bool
    public var preferredAccidental: AccidentalPreference

    public init(
        root: NotePitch,
        isMinor: Bool = false,
        preferredAccidental: AccidentalPreference = .auto
    ) {
        self.root = root
        self.isMinor = isMinor
        self.preferredAccidental = preferredAccidental
    }

    /// Parses key strings such as `"G"`, `"F#m"`, `"Bb minor"`, `"Key of Eb"`, `"C#m"`, etc.
    public init?(parsing raw: String) {
        var working = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !working.isEmpty else { return nil }

        if working.lowercased().hasPrefix("key of ") {
            working = String(working.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !working.isEmpty else { return nil }

        var isMinor = false
        let lower = working.lowercased()
        if lower.hasSuffix(" minor") {
            isMinor = true
            working = String(working.dropLast(6)).trimmingCharacters(in: .whitespacesAndNewlines)
        } else if lower.hasSuffix(" min") {
            isMinor = true
            working = String(working.dropLast(4)).trimmingCharacters(in: .whitespacesAndNewlines)
        } else if lower.hasSuffix(" major") {
            working = String(working.dropLast(6)).trimmingCharacters(in: .whitespacesAndNewlines)
        } else if lower.hasSuffix(" maj") {
            working = String(working.dropLast(4)).trimmingCharacters(in: .whitespacesAndNewlines)
        } else if lower.hasSuffix("m"), working.count >= 2 {
            isMinor = true
            working = String(working.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Normalize lowercase note letter (e.g. "g" -> "G") while preserving accidental "b"
        guard let first = working.first else { return nil }
        let normalizedNote = String(first).uppercased() + String(working.dropFirst())
        guard let parsed = NotePitch.parse(normalizedNote) else { return nil }

        let pref: AccidentalPreference
        if parsed.hadFlat {
            pref = .flats
        } else if parsed.hadSharp {
            pref = .sharps
        } else {
            pref = .auto
        }

        self.init(root: parsed.pitch, isMinor: isMinor, preferredAccidental: pref)
    }

    /// Whether chords in this key should default to flat spellings.
    public var shouldUseFlats: Bool {
        switch preferredAccidental {
        case .flats:
            return true
        case .sharps:
            return false
        case .auto:
            if isMinor {
                // Dm, Gm, Cm, Fm, Bbm, Ebm
                return [2, 7, 0, 5, 10, 3].contains(root.rawValue)
            } else {
                // F, Bb, Eb, Ab, Db, Gb
                return [5, 10, 3, 8, 1, 6].contains(root.rawValue)
            }
        }
    }

    public var displayName: String {
        let rootName = root.name(preferFlats: shouldUseFlats)
        return isMinor ? "\(rootName)m" : rootName
    }

    public func transposed(bySemitones semitones: Int) -> MusicalKey {
        guard semitones != 0 else { return self }
        let newRoot = root.transposed(by: semitones)
        // When transposing, use auto key-signature spelling unless explicitly forced to flats/sharps
        // by a non-natural original accidental? Key-signature auto is cleaner (e.g. G + 1 -> Ab, not G#).
        return MusicalKey(root: newRoot, isMinor: isMinor, preferredAccidental: .auto)
    }

    /// Semitone delta from `self` to `other` (`0...11`).
    public func semitones(to other: MusicalKey) -> Int {
        root.semitones(to: other.root)
    }
}
