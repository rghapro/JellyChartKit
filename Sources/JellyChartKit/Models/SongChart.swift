import Foundation
import CryptoKit

/// Whether a chart is stored as structured chord/lyric lines or a fallback PDF document.
public enum ChartSourceFormat: String, Codable, Sendable, Hashable {
    case structured
    case pdf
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

    public init(
        arrangementSectionId: UUID? = nil,
        arrangementSectionName: String,
        chartSectionId: UUID
    ) {
        self.arrangementSectionId = arrangementSectionId
        self.arrangementSectionName = arrangementSectionName
        self.chartSectionId = chartSectionId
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
    public var revisionHash: String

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
        self.revisionHash = revisionHash ?? ""
        if revisionHash == nil || revisionHash?.isEmpty == true {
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
    }

    /// Computes a deterministic SHA-256 hex digest over the chart's content.
    public func computeRevisionHash() -> String {
        let payload = CanonicalHashPayload(
            schemaVersion: schemaVersion,
            title: title,
            artist: artist,
            baseKey: baseKey,
            sourceFormat: sourceFormat,
            sections: sections,
            sectionBindings: sectionBindings,
            pdfFilename: pdfFilename,
            pdfSectionAnchors: pdfSectionAnchors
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
