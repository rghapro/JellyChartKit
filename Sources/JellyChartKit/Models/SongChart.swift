import Foundation
import CryptoKit

/// Whether a chart is stored as structured chord/lyric lines, a PDF document, or a MusicXML score.
public enum ChartSourceFormat: String, Codable, Sendable, Hashable {
    case structured
    case pdf
    case musicXml
}

/// Target instrument or role for a chart variant on a song.
public enum ChartInstrumentRole: String, Codable, Sendable, CaseIterable, Hashable {
    case chordChart
    case leadSheet
    case piano
    case keys
    case vocals
    case acousticGuitar
    case electricGuitar
    case bass
    case drums
    case brass
    case strings
    case other

    public var displayName: String {
        switch self {
        case .chordChart: return "Chord Chart"
        case .leadSheet: return "Lead Sheet"
        case .piano: return "Piano"
        case .keys: return "Keys"
        case .vocals: return "Vocals"
        case .acousticGuitar: return "Acoustic Guitar"
        case .electricGuitar: return "Electric Guitar"
        case .bass: return "Bass"
        case .drums: return "Drums"
        case .brass: return "Brass"
        case .strings: return "Strings"
        case .other: return "Other"
        }
    }
}

/// Measure-range anchor inside an attached MusicXML score for a PeanutButter arrangement section.
public struct MusicXmlSectionAnchor: Equatable, Hashable, Sendable, Codable {
    public var arrangementSectionId: UUID?
    public var arrangementSectionName: String
    public var startMeasure: Int
    public var endMeasure: Int?

    public init(
        arrangementSectionId: UUID? = nil,
        arrangementSectionName: String,
        startMeasure: Int,
        endMeasure: Int? = nil
    ) {
        self.arrangementSectionId = arrangementSectionId
        self.arrangementSectionName = arrangementSectionName
        let clampedStart = max(1, startMeasure)
        self.startMeasure = clampedStart
        self.endMeasure = endMeasure.map { max(clampedStart, $0) }
    }
}

/// A single chord-above-lyric slice inside a `ChartLine`.
public struct ChordLyricSegment: Equatable, Hashable, Sendable, Codable {
    public var chord: String?
    public var lyric: String

    public init(chord: String? = nil, lyric: String = "") {
        self.chord = chord
        self.lyric = lyric
    }
}

/// Semantic kind of a line in a `ChartSection`.
public enum ChartLineKind: String, Codable, Sendable, Hashable {
    case lyricAndChords
    case chordsOnly
    case lyricsOnly
    case comment
    case empty
}

/// One visual row inside a `ChartSection`.
public struct ChartLine: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: UUID
    public var kind: ChartLineKind
    public var segments: [ChordLyricSegment]

    public init(
        id: UUID = UUID(),
        kind: ChartLineKind,
        segments: [ChordLyricSegment] = []
    ) {
        self.id = id
        self.kind = kind
        self.segments = segments
    }

    /// Plain lyric text concatenated across all segments.
    public var plainLyrics: String {
        segments.map(\.lyric).joined()
    }
}

/// Canonical section block (e.g. `Verse 1`, `Chorus`, `Bridge`) inside a `SongChart`.
public struct ChartSection: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: UUID
    public var name: String
    public var abbreviation: String
    public var lines: [ChartLine]

    public init(
        id: UUID = UUID(),
        name: String,
        abbreviation: String? = nil,
        lines: [ChartLine] = []
    ) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation ?? SectionAbbreviation.abbreviate(name)
        self.lines = lines
    }
}

/// Explicit binding from a PeanutButter arrangement section to a canonical `ChartSection`.
public struct SectionBinding: Equatable, Hashable, Sendable, Codable {
    public var arrangementSectionId: UUID?
    public var arrangementSectionName: String
    public var chartSectionId: UUID
    public var startLineIndex: Int?
    public var endLineIndex: Int?

    public init(
        arrangementSectionId: UUID? = nil,
        arrangementSectionName: String,
        chartSectionId: UUID,
        startLineIndex: Int? = nil,
        endLineIndex: Int? = nil
    ) {
        self.arrangementSectionId = arrangementSectionId
        self.arrangementSectionName = arrangementSectionName
        self.chartSectionId = chartSectionId
        self.startLineIndex = startLineIndex
        self.endLineIndex = endLineIndex
    }
}

/// Scroll/page anchor inside an attached PDF chart for a given `ChartSection`.
public struct PDFSectionAnchor: Equatable, Hashable, Sendable, Codable {
    public var chartSectionId: UUID
    public var pageIndex: Int
    public var normalizedY: Double

    public init(chartSectionId: UUID, pageIndex: Int, normalizedY: Double) {
        self.chartSectionId = chartSectionId
        self.pageIndex = max(0, pageIndex)
        self.normalizedY = max(0.0, min(1.0, normalizedY))
    }
}

/// Portable `.jellychart` document (`schemaVersion = 1`).
public struct SongChart: Identifiable, Equatable, Hashable, Sendable, Codable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public let id: UUID
    public var title: String
    public var artist: String
    public var baseKey: String
    public var sourceFormat: ChartSourceFormat
    public var sections: [ChartSection]
    public var sectionBindings: [SectionBinding]
    public var pdfFilename: String?
    public var pdfSectionAnchors: [PDFSectionAnchor]
    public var musicXmlFilename: String?
    public var musicXmlSectionAnchors: [MusicXmlSectionAnchor]
    public var hiddenPartIds: [String]
    public var cutMeasures: [Int]
    public var revisionHash: String

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case id
        case title
        case artist
        case baseKey
        case sourceFormat
        case sections
        case sectionBindings
        case pdfFilename
        case pdfSectionAnchors
        case musicXmlFilename
        case musicXmlSectionAnchors
        case hiddenPartIds
        case cutMeasures
        case revisionHash
    }

    public init(
        schemaVersion: Int = SongChart.currentSchemaVersion,
        id: UUID = UUID(),
        title: String = "",
        artist: String = "",
        baseKey: String = "C",
        sourceFormat: ChartSourceFormat = .structured,
        sections: [ChartSection] = [],
        sectionBindings: [SectionBinding] = [],
        pdfFilename: String? = nil,
        pdfSectionAnchors: [PDFSectionAnchor] = [],
        musicXmlFilename: String? = nil,
        musicXmlSectionAnchors: [MusicXmlSectionAnchor] = [],
        hiddenPartIds: [String] = [],
        cutMeasures: [Int] = [],
        revisionHash: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.title = title
        self.artist = artist
        self.baseKey = baseKey
        self.sourceFormat = sourceFormat
        self.sections = sections
        self.sectionBindings = sectionBindings
        self.pdfFilename = pdfFilename
        self.pdfSectionAnchors = pdfSectionAnchors
        self.musicXmlFilename = musicXmlFilename
        self.musicXmlSectionAnchors = musicXmlSectionAnchors
        self.hiddenPartIds = hiddenPartIds
        self.cutMeasures = cutMeasures
        self.revisionHash = revisionHash ?? ""
        if revisionHash == nil || revisionHash?.isEmpty == true {
            self.revisionHash = computeRevisionHash()
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? SongChart.currentSchemaVersion
        self.id = try c.decode(UUID.self, forKey: .id)
        self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        self.artist = try c.decodeIfPresent(String.self, forKey: .artist) ?? ""
        self.baseKey = try c.decodeIfPresent(String.self, forKey: .baseKey) ?? "C"
        self.sourceFormat = try c.decodeIfPresent(ChartSourceFormat.self, forKey: .sourceFormat) ?? .structured
        self.sections = try c.decodeIfPresent([ChartSection].self, forKey: .sections) ?? []
        self.sectionBindings = try c.decodeIfPresent([SectionBinding].self, forKey: .sectionBindings) ?? []
        self.pdfFilename = try c.decodeIfPresent(String.self, forKey: .pdfFilename)
        self.pdfSectionAnchors = try c.decodeIfPresent([PDFSectionAnchor].self, forKey: .pdfSectionAnchors) ?? []
        self.musicXmlFilename = try c.decodeIfPresent(String.self, forKey: .musicXmlFilename)
        self.musicXmlSectionAnchors = try c.decodeIfPresent([MusicXmlSectionAnchor].self, forKey: .musicXmlSectionAnchors) ?? []
        self.hiddenPartIds = try c.decodeIfPresent([String].self, forKey: .hiddenPartIds) ?? []
        self.cutMeasures = try c.decodeIfPresent([Int].self, forKey: .cutMeasures) ?? []
        let decodedHash = try c.decodeIfPresent(String.self, forKey: .revisionHash) ?? ""
        self.revisionHash = decodedHash
        if decodedHash.isEmpty {
            self.revisionHash = computeRevisionHash()
        }
    }

    private struct CanonicalHashPayload: Codable {
        let schemaVersion: Int
        let title: String
        let artist: String
        let baseKey: String
        let sourceFormat: ChartSourceFormat
        let sections: [ChartSection]
        let sectionBindings: [SectionBinding]
        let pdfFilename: String?
        let pdfSectionAnchors: [PDFSectionAnchor]
        let musicXmlFilename: String?
        let musicXmlSectionAnchors: [MusicXmlSectionAnchor]?
        let hiddenPartIds: [String]?
        let cutMeasures: [Int]?
    }

    /// Computes a deterministic SHA-256 hex digest over the chart's content.
    public func computeRevisionHash() -> String {
        let includeMusicXml = sourceFormat == .musicXml
            || musicXmlFilename != nil
            || !musicXmlSectionAnchors.isEmpty
            || !hiddenPartIds.isEmpty
            || !cutMeasures.isEmpty
        let payload = CanonicalHashPayload(
            schemaVersion: schemaVersion,
            title: title,
            artist: artist,
            baseKey: baseKey,
            sourceFormat: sourceFormat,
            sections: sections,
            sectionBindings: sectionBindings,
            pdfFilename: pdfFilename,
            pdfSectionAnchors: pdfSectionAnchors,
            musicXmlFilename: includeMusicXml ? musicXmlFilename : nil,
            musicXmlSectionAnchors: includeMusicXml ? musicXmlSectionAnchors : nil,
            hiddenPartIds: includeMusicXml ? hiddenPartIds : nil,
            cutMeasures: includeMusicXml ? cutMeasures : nil
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(payload) else {
            return ""
        }
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public mutating func refreshRevisionHash() {
        revisionHash = computeRevisionHash()
    }
}
