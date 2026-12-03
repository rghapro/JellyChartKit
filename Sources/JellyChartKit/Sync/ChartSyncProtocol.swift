import Foundation

public let ChartSyncProtocolVersion: Int = 1

/// Role declared by a WebSocket client during handshake.
public enum ChartClientRole: String, Codable, Sendable, Hashable {
    case charts
}

/// Client-to-server handshake frame sent immediately after WebSocket connect.
public struct ChartClientHello: Codable, Sendable, Equatable {
    public var type: String
    public var role: ChartClientRole
    public var deviceName: String
    public var protocolVersion: Int
    public var passcode: String?

    public init(
        role: ChartClientRole = .charts,
        deviceName: String,
        protocolVersion: Int = ChartSyncProtocolVersion,
        passcode: String? = nil
    ) {
        self.type = "hello"
        self.role = role
        self.deviceName = deviceName
        self.protocolVersion = protocolVersion
        self.passcode = passcode
    }
}

/// Server-to-client handshake acceptance frame.
public struct ChartServerWelcome: Codable, Sendable, Equatable {
    public var type: String
    public var protocolVersion: Int
    public var hostName: String
    public var peerUUID: String
    public var setlistId: UUID
    public var activeSongIndex: Int

    public init(
        protocolVersion: Int = ChartSyncProtocolVersion,
        hostName: String,
        peerUUID: String,
        setlistId: UUID,
        activeSongIndex: Int
    ) {
        self.type = "welcome"
        self.protocolVersion = protocolVersion
        self.hostName = hostName
        self.peerUUID = peerUUID
        self.setlistId = setlistId
        self.activeSongIndex = activeSongIndex
    }
}

/// Summary of a directional cue for setlist/bundle metadata.
public struct DirectionalCueSummary: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var time: TimeInterval
    public var label: String
    public var sectionId: UUID?

    public init(id: UUID = UUID(), time: TimeInterval, label: String, sectionId: UUID? = nil) {
        self.id = id
        self.time = time
        self.label = label
        self.sectionId = sectionId
    }
}

/// Metadata for one chart or instrument part attached to a song.
public struct ChartVariantSummary: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let name: String
    public let instrumentRole: ChartInstrumentRole
    public let sourceFormat: ChartSourceFormat
    public let revisionHash: String?
    public let hasPdf: Bool
    public let hasMusicXml: Bool
    public let partNames: [String]
    public let isDefault: Bool

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case instrumentRole
        case sourceFormat
        case revisionHash
        case hasPdf
        case hasMusicXml
        case partNames
        case isDefault
    }

    public init(
        id: UUID = UUID(),
        name: String,
        instrumentRole: ChartInstrumentRole = .chordChart,
        sourceFormat: ChartSourceFormat = .structured,
        revisionHash: String? = nil,
        hasPdf: Bool = false,
        hasMusicXml: Bool = false,
        partNames: [String] = [],
        isDefault: Bool = false
    ) {
        self.id = id
        self.name = name
        self.instrumentRole = instrumentRole
        self.sourceFormat = sourceFormat
        self.revisionHash = revisionHash
        self.hasPdf = hasPdf
        self.hasMusicXml = hasMusicXml
        self.partNames = partNames
        self.isDefault = isDefault
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(UUID.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.instrumentRole = try c.decodeIfPresent(ChartInstrumentRole.self, forKey: .instrumentRole) ?? .chordChart
        self.sourceFormat = try c.decodeIfPresent(ChartSourceFormat.self, forKey: .sourceFormat) ?? .structured
        self.revisionHash = try c.decodeIfPresent(String.self, forKey: .revisionHash)
        self.hasPdf = try c.decodeIfPresent(Bool.self, forKey: .hasPdf) ?? false
        self.hasMusicXml = try c.decodeIfPresent(Bool.self, forKey: .hasMusicXml) ?? false
        self.partNames = try c.decodeIfPresent([String].self, forKey: .partNames) ?? []
        self.isDefault = try c.decodeIfPresent(Bool.self, forKey: .isDefault) ?? false
    }
}

/// Metadata for one song in `ChartSetlistResponse` or `JellySetlistBundle`.
public struct ChartSetlistSongSummary: Identifiable, Codable, Sendable, Equatable, Hashable {
    public var id: UUID { songId }
    public let songId: UUID
    public let sourceSongId: UUID?
    public let title: String
    public let artist: String
    public let bpm: Double
    public let originalKey: String
    public let effectiveKey: String
    public let transposeSemitones: Int
    public let timeSignatureNumerator: Int
    public let timeSignatureDenominator: Int
    public let sections: [ArrangementSectionRef]
    public let directionalCues: [DirectionalCueSummary]
    public let chartRevisionHash: String?
    public let hasPdf: Bool
    public let skipInCharts: Bool
    public let transitionType: String?
    public let transitionStartTime: TimeInterval?
    public let chartVariants: [ChartVariantSummary]

    private enum CodingKeys: String, CodingKey {
        case songId
        case sourceSongId
        case title
        case artist
        case bpm
        case originalKey
        case effectiveKey
        case transposeSemitones
        case timeSignatureNumerator
        case timeSignatureDenominator
        case sections
        case directionalCues
        case chartRevisionHash
        case hasPdf
        case skipInCharts
        case transitionType
        case transitionStartTime
        case chartVariants
    }

    public init(
        songId: UUID,
        sourceSongId: UUID? = nil,
        title: String,
        artist: String,
        bpm: Double,
        originalKey: String,
        effectiveKey: String,
        transposeSemitones: Int,
        timeSignatureNumerator: Int = 4,
        timeSignatureDenominator: Int = 4,
        sections: [ArrangementSectionRef] = [],
        directionalCues: [DirectionalCueSummary] = [],
        chartRevisionHash: String? = nil,
        hasPdf: Bool = false,
        skipInCharts: Bool = false,
        transitionType: String? = nil,
        transitionStartTime: TimeInterval? = nil,
        chartVariants: [ChartVariantSummary] = []
    ) {
        self.songId = songId
        self.sourceSongId = sourceSongId
        self.title = title
        self.artist = artist
        self.bpm = bpm
        self.originalKey = originalKey
        self.effectiveKey = effectiveKey
        self.transposeSemitones = transposeSemitones
        self.timeSignatureNumerator = timeSignatureNumerator
        self.timeSignatureDenominator = timeSignatureDenominator
        self.sections = sections
        self.directionalCues = directionalCues
        self.chartRevisionHash = chartRevisionHash
        self.hasPdf = hasPdf
        self.skipInCharts = skipInCharts
        self.transitionType = transitionType
        self.transitionStartTime = transitionStartTime
        self.chartVariants = chartVariants
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.songId = try c.decode(UUID.self, forKey: .songId)
        self.sourceSongId = try c.decodeIfPresent(UUID.self, forKey: .sourceSongId)
        self.title = try c.decode(String.self, forKey: .title)
        self.artist = try c.decode(String.self, forKey: .artist)
        self.bpm = try c.decode(Double.self, forKey: .bpm)
        self.originalKey = try c.decode(String.self, forKey: .originalKey)
        self.effectiveKey = try c.decode(String.self, forKey: .effectiveKey)
        self.transposeSemitones = try c.decode(Int.self, forKey: .transposeSemitones)
        self.timeSignatureNumerator = try c.decodeIfPresent(Int.self, forKey: .timeSignatureNumerator) ?? 4
        self.timeSignatureDenominator = try c.decodeIfPresent(Int.self, forKey: .timeSignatureDenominator) ?? 4
        self.sections = try c.decodeIfPresent([ArrangementSectionRef].self, forKey: .sections) ?? []
        self.directionalCues = try c.decodeIfPresent([DirectionalCueSummary].self, forKey: .directionalCues) ?? []
        self.chartRevisionHash = try c.decodeIfPresent(String.self, forKey: .chartRevisionHash)
        self.hasPdf = try c.decodeIfPresent(Bool.self, forKey: .hasPdf) ?? false
        self.skipInCharts = try c.decodeIfPresent(Bool.self, forKey: .skipInCharts) ?? false
        self.transitionType = try c.decodeIfPresent(String.self, forKey: .transitionType)
        self.transitionStartTime = try c.decodeIfPresent(TimeInterval.self, forKey: .transitionStartTime)
        self.chartVariants = try c.decodeIfPresent([ChartVariantSummary].self, forKey: .chartVariants) ?? []
    }
}

/// Response returned by `GET /api/charts/setlist`.
public struct ChartSetlistResponse: Codable, Sendable, Equatable {
    public let protocolVersion: Int
    public let setlistId: UUID
    public let setlistName: String
    public let activeSongIndex: Int
    public let songs: [ChartSetlistSongSummary]

    public init(
        protocolVersion: Int = ChartSyncProtocolVersion,
        setlistId: UUID,
        setlistName: String,
        activeSongIndex: Int,
        songs: [ChartSetlistSongSummary]
    ) {
        self.protocolVersion = protocolVersion
        self.setlistId = setlistId
        self.setlistName = setlistName
        self.activeSongIndex = activeSongIndex
        self.songs = songs
    }
}

/// Offline `.jellyset` bundle written to BYOC folders for home rehearsal.
public struct JellySetlistBundle: Codable, Sendable, Equatable {
    public let schemaVersion: Int
    public let setlistId: UUID
    public let setlistName: String
    public let exportedAt: Date
    public let songs: [ChartSetlistSongSummary]
    public let charts: [String: SongChart]
    public let variantCharts: [String: SongChart]?
    public let variantMusicXml: [String: String]?

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case setlistId
        case setlistName
        case exportedAt
        case songs
        case charts
        case variantCharts
        case variantMusicXml
    }

    public init(
        schemaVersion: Int = SongChart.currentSchemaVersion,
        setlistId: UUID,
        setlistName: String,
        exportedAt: Date = Date(),
        songs: [ChartSetlistSongSummary],
        charts: [String: SongChart],
        variantCharts: [String: SongChart]? = nil,
        variantMusicXml: [String: String]? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.setlistId = setlistId
        self.setlistName = setlistName
        self.exportedAt = exportedAt
        self.songs = songs
        self.charts = charts
        self.variantCharts = variantCharts
        self.variantMusicXml = variantMusicXml
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? SongChart.currentSchemaVersion
        self.setlistId = try c.decode(UUID.self, forKey: .setlistId)
        self.setlistName = try c.decode(String.self, forKey: .setlistName)
        self.exportedAt = try c.decodeIfPresent(Date.self, forKey: .exportedAt) ?? Date()
        self.songs = try c.decode([ChartSetlistSongSummary].self, forKey: .songs)
        self.charts = try c.decode([String: SongChart].self, forKey: .charts)
        self.variantCharts = try c.decodeIfPresent([String: SongChart].self, forKey: .variantCharts)
        self.variantMusicXml = try c.decodeIfPresent([String: String].self, forKey: .variantMusicXml)
    }
}

/// Flat `type`-tagged WebSocket sync events broadcast by PeanutButter to `charts` clients.
public enum ChartSyncEvent: Codable, Sendable, Equatable {
    case authRequired
    case authFailed(locked: Bool)
    case setlistUpdated(setlistId: UUID, setlistName: String, activeSongIndex: Int)
    case songChanged(
        songIndex: Int,
        songId: UUID,
        sourceSongId: UUID?,
        title: String,
        effectiveKey: String,
        originalKey: String,
        transposeSemitones: Int,
        bpm: Double,
        timeSignatureNumerator: Int,
        timeSignatureDenominator: Int,
        chartRevisionHash: String?
    )
    case sectionStarted(songId: UUID, sectionId: UUID, sectionIndex: Int, sectionName: String, startTime: TimeInterval)
    case sectionNext(songId: UUID, sectionId: UUID?, sectionIndex: Int?, sectionName: String?)
    case sectionEnqueued(songId: UUID, sectionId: UUID?, sectionIndex: Int?, sectionName: String?)
    case loopChanged(songId: UUID, isLoopActive: Bool, loopMode: String, loopedSectionId: UUID?)
    case keyChanged(songId: UUID, originalKey: String, effectiveKey: String, transposeSemitones: Int)
    case tempoChanged(songId: UUID, bpm: Double, timeSignatureNumerator: Int, timeSignatureDenominator: Int)
    case directionalCueFired(songId: UUID, cueId: UUID, label: String, sectionId: UUID?)
    case transportTick(songId: UUID, isPlaying: Bool, currentTime: TimeInterval, bar: Int, beat: Int, hostTimestamp: TimeInterval)
    case heartbeat(hostTimestamp: TimeInterval)

    private enum CodingKeys: String, CodingKey {
        case type
        case locked
        case setlistId
        case setlistName
        case activeSongIndex
        case songIndex
        case songId
        case sourceSongId
        case title
        case effectiveKey
        case originalKey
        case transposeSemitones
        case bpm
        case timeSignatureNumerator
        case timeSignatureDenominator
        case chartRevisionHash
        case sectionId
        case sectionIndex
        case sectionName
        case startTime
        case isLoopActive
        case loopMode
        case loopedSectionId
        case cueId
        case label
        case isPlaying
        case currentTime
        case bar
        case beat
        case hostTimestamp
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "authRequired":
            self = .authRequired
        case "authFailed":
            self = .authFailed(locked: try c.decodeIfPresent(Bool.self, forKey: .locked) ?? false)
        case "setlistUpdated":
            self = .setlistUpdated(
                setlistId: try c.decode(UUID.self, forKey: .setlistId),
                setlistName: try c.decode(String.self, forKey: .setlistName),
                activeSongIndex: try c.decode(Int.self, forKey: .activeSongIndex)
            )
        case "songChanged":
            self = .songChanged(
                songIndex: try c.decode(Int.self, forKey: .songIndex),
                songId: try c.decode(UUID.self, forKey: .songId),
                sourceSongId: try c.decodeIfPresent(UUID.self, forKey: .sourceSongId),
                title: try c.decode(String.self, forKey: .title),
                effectiveKey: try c.decode(String.self, forKey: .effectiveKey),
                originalKey: try c.decode(String.self, forKey: .originalKey),
                transposeSemitones: try c.decode(Int.self, forKey: .transposeSemitones),
                bpm: try c.decode(Double.self, forKey: .bpm),
                timeSignatureNumerator: try c.decode(Int.self, forKey: .timeSignatureNumerator),
                timeSignatureDenominator: try c.decode(Int.self, forKey: .timeSignatureDenominator),
                chartRevisionHash: try c.decodeIfPresent(String.self, forKey: .chartRevisionHash)
            )
        case "sectionStarted":
            self = .sectionStarted(
                songId: try c.decode(UUID.self, forKey: .songId),
                sectionId: try c.decode(UUID.self, forKey: .sectionId),
                sectionIndex: try c.decode(Int.self, forKey: .sectionIndex),
                sectionName: try c.decode(String.self, forKey: .sectionName),
                startTime: try c.decode(TimeInterval.self, forKey: .startTime)
            )
        case "sectionNext":
            self = .sectionNext(
                songId: try c.decode(UUID.self, forKey: .songId),
                sectionId: try c.decodeIfPresent(UUID.self, forKey: .sectionId),
                sectionIndex: try c.decodeIfPresent(Int.self, forKey: .sectionIndex),
                sectionName: try c.decodeIfPresent(String.self, forKey: .sectionName)
            )
        case "sectionEnqueued":
            self = .sectionEnqueued(
                songId: try c.decode(UUID.self, forKey: .songId),
                sectionId: try c.decodeIfPresent(UUID.self, forKey: .sectionId),
                sectionIndex: try c.decodeIfPresent(Int.self, forKey: .sectionIndex),
                sectionName: try c.decodeIfPresent(String.self, forKey: .sectionName)
            )
        case "loopChanged":
            self = .loopChanged(
                songId: try c.decode(UUID.self, forKey: .songId),
                isLoopActive: try c.decode(Bool.self, forKey: .isLoopActive),
                loopMode: try c.decode(String.self, forKey: .loopMode),
                loopedSectionId: try c.decodeIfPresent(UUID.self, forKey: .loopedSectionId)
            )
        case "keyChanged":
            self = .keyChanged(
                songId: try c.decode(UUID.self, forKey: .songId),
                originalKey: try c.decode(String.self, forKey: .originalKey),
                effectiveKey: try c.decode(String.self, forKey: .effectiveKey),
                transposeSemitones: try c.decode(Int.self, forKey: .transposeSemitones)
            )
        case "tempoChanged":
            self = .tempoChanged(
                songId: try c.decode(UUID.self, forKey: .songId),
                bpm: try c.decode(Double.self, forKey: .bpm),
                timeSignatureNumerator: try c.decode(Int.self, forKey: .timeSignatureNumerator),
                timeSignatureDenominator: try c.decode(Int.self, forKey: .timeSignatureDenominator)
            )
        case "directionalCueFired":
            self = .directionalCueFired(
                songId: try c.decode(UUID.self, forKey: .songId),
                cueId: try c.decode(UUID.self, forKey: .cueId),
                label: try c.decode(String.self, forKey: .label),
                sectionId: try c.decodeIfPresent(UUID.self, forKey: .sectionId)
            )
        case "transportTick":
            self = .transportTick(
                songId: try c.decode(UUID.self, forKey: .songId),
                isPlaying: try c.decode(Bool.self, forKey: .isPlaying),
                currentTime: try c.decode(TimeInterval.self, forKey: .currentTime),
                bar: try c.decode(Int.self, forKey: .bar),
                beat: try c.decode(Int.self, forKey: .beat),
                hostTimestamp: try c.decode(TimeInterval.self, forKey: .hostTimestamp)
            )
        case "heartbeat":
            self = .heartbeat(hostTimestamp: try c.decode(TimeInterval.self, forKey: .hostTimestamp))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: c,
                debugDescription: "Unknown ChartSyncEvent type '\(type)'"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .authRequired:
            try c.encode("authRequired", forKey: .type)
        case .authFailed(let locked):
            try c.encode("authFailed", forKey: .type)
            try c.encode(locked, forKey: .locked)
        case .setlistUpdated(let setlistId, let setlistName, let activeSongIndex):
            try c.encode("setlistUpdated", forKey: .type)
            try c.encode(setlistId, forKey: .setlistId)
            try c.encode(setlistName, forKey: .setlistName)
            try c.encode(activeSongIndex, forKey: .activeSongIndex)
        case .songChanged(
            let songIndex,
            let songId,
            let sourceSongId,
            let title,
            let effectiveKey,
            let originalKey,
            let transposeSemitones,
            let bpm,
            let timeSignatureNumerator,
            let timeSignatureDenominator,
            let chartRevisionHash
        ):
            try c.encode("songChanged", forKey: .type)
            try c.encode(songIndex, forKey: .songIndex)
            try c.encode(songId, forKey: .songId)
            try c.encodeIfPresent(sourceSongId, forKey: .sourceSongId)
            try c.encode(title, forKey: .title)
            try c.encode(effectiveKey, forKey: .effectiveKey)
            try c.encode(originalKey, forKey: .originalKey)
            try c.encode(transposeSemitones, forKey: .transposeSemitones)
            try c.encode(bpm, forKey: .bpm)
            try c.encode(timeSignatureNumerator, forKey: .timeSignatureNumerator)
            try c.encode(timeSignatureDenominator, forKey: .timeSignatureDenominator)
            try c.encodeIfPresent(chartRevisionHash, forKey: .chartRevisionHash)
        case .sectionStarted(let songId, let sectionId, let sectionIndex, let sectionName, let startTime):
            try c.encode("sectionStarted", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(sectionId, forKey: .sectionId)
            try c.encode(sectionIndex, forKey: .sectionIndex)
            try c.encode(sectionName, forKey: .sectionName)
            try c.encode(startTime, forKey: .startTime)
        case .sectionNext(let songId, let sectionId, let sectionIndex, let sectionName):
            try c.encode("sectionNext", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encodeIfPresent(sectionId, forKey: .sectionId)
            try c.encodeIfPresent(sectionIndex, forKey: .sectionIndex)
            try c.encodeIfPresent(sectionName, forKey: .sectionName)
        case .sectionEnqueued(let songId, let sectionId, let sectionIndex, let sectionName):
            try c.encode("sectionEnqueued", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encodeIfPresent(sectionId, forKey: .sectionId)
            try c.encodeIfPresent(sectionIndex, forKey: .sectionIndex)
            try c.encodeIfPresent(sectionName, forKey: .sectionName)
        case .loopChanged(let songId, let isLoopActive, let loopMode, let loopedSectionId):
            try c.encode("loopChanged", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(isLoopActive, forKey: .isLoopActive)
            try c.encode(loopMode, forKey: .loopMode)
            try c.encodeIfPresent(loopedSectionId, forKey: .loopedSectionId)
        case .keyChanged(let songId, let originalKey, let effectiveKey, let transposeSemitones):
            try c.encode("keyChanged", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(originalKey, forKey: .originalKey)
            try c.encode(effectiveKey, forKey: .effectiveKey)
            try c.encode(transposeSemitones, forKey: .transposeSemitones)
        case .tempoChanged(let songId, let bpm, let timeSignatureNumerator, let timeSignatureDenominator):
            try c.encode("tempoChanged", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(bpm, forKey: .bpm)
            try c.encode(timeSignatureNumerator, forKey: .timeSignatureNumerator)
            try c.encode(timeSignatureDenominator, forKey: .timeSignatureDenominator)
        case .directionalCueFired(let songId, let cueId, let label, let sectionId):
            try c.encode("directionalCueFired", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(cueId, forKey: .cueId)
            try c.encode(label, forKey: .label)
            try c.encodeIfPresent(sectionId, forKey: .sectionId)
        case .transportTick(let songId, let isPlaying, let currentTime, let bar, let beat, let hostTimestamp):
            try c.encode("transportTick", forKey: .type)
            try c.encode(songId, forKey: .songId)
            try c.encode(isPlaying, forKey: .isPlaying)
            try c.encode(currentTime, forKey: .currentTime)
            try c.encode(bar, forKey: .bar)
            try c.encode(beat, forKey: .beat)
            try c.encode(hostTimestamp, forKey: .hostTimestamp)
        case .heartbeat(let hostTimestamp):
            try c.encode("heartbeat", forKey: .type)
            try c.encode(hostTimestamp, forKey: .hostTimestamp)
        }
    }
}
