import Foundation

/// Lightweight reference to a PeanutButter `SongSection` in the active arrangement.
public struct ArrangementSectionRef: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: UUID
    public var name: String
    public var abbreviation: String
    public var colorHex: String?
    public var startTime: Double?
    public var endTime: Double?

    public init(
        id: UUID = UUID(),
        name: String,
        abbreviation: String? = nil,
        colorHex: String? = nil,
        startTime: Double? = nil,
        endTime: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation ?? SectionAbbreviation.abbreviate(name)
        self.colorHex = colorHex
        self.startTime = startTime
        self.endTime = endTime
    }
}

/// How an arrangement section was matched to a `ChartSection`.
public enum SectionMatchReason: String, Codable, Sendable, Hashable {
    case explicitId
    case explicitName
    case exactName
    case baseName
    case abbreviation
    case unbound
}

/// Output of `SectionMapper.resolve`, pairing an arrangement occurrence with its chart content.
public struct ResolvedChartSection: Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID { arrangementSection.id }
    public let arrangementSection: ArrangementSectionRef
    public let chartSection: ChartSection?
    public let matchReason: SectionMatchReason

    public init(
        arrangementSection: ArrangementSectionRef,
        chartSection: ChartSection?,
        matchReason: SectionMatchReason
    ) {
        self.arrangementSection = arrangementSection
        self.chartSection = chartSection
        self.matchReason = matchReason
    }
}

/// One visual chart card grouping one or more consecutive arrangement sections
/// that resolve to the same `ChartSection`.
public struct GroupedChartSection: Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID { primaryArrangementSection.id }
    public let arrangementSections: [ArrangementSectionRef]
    public let chartSection: ChartSection?
    public let matchReason: SectionMatchReason

    public var primaryArrangementSection: ArrangementSectionRef { arrangementSections[0] }
    public var arrangementSectionIds: [UUID] { arrangementSections.map(\.id) }
    public var spanCount: Int { arrangementSections.count }

    public init(
        arrangementSections: [ArrangementSectionRef],
        chartSection: ChartSection?,
        matchReason: SectionMatchReason
    ) {
        precondition(!arrangementSections.isEmpty, "GroupedChartSection requires at least one arrangementSection")
        self.arrangementSections = arrangementSections
        self.chartSection = chartSection
        self.matchReason = matchReason
    }

    public func contains(arrangementSectionId: UUID?) -> Bool {
        guard let id = arrangementSectionId else { return false }
        return arrangementSections.contains(where: { $0.id == id })
    }

    public func activePartIndex(for arrangementSectionId: UUID?) -> Int? {
        guard let id = arrangementSectionId else { return nil }
        return arrangementSections.firstIndex(where: { $0.id == id })
    }
}

/// Standardized section header detection and abbreviation helpers aligned with PeanutButter.
public enum SectionAbbreviation {
    private static let knownHeaderPrefixes = [
        "count in", "count-in", "count off", "count-off", "click",
        "intro", "verse", "pre-chorus", "pre chorus", "prechorus",
        "post-chorus", "post chorus", "postchorus", "chorus",
        "bridge", "interlude", "instrumental", "turnaround", "turn around",
        "vamp", "tag", "outro", "ending", "solo", "refrain", "passage",
        "breakdown", "acapella", "a cappella", "channel", "rap"
    ]

    /// Produces shorthand section pills (`I`, `V1`, `Pc`, `C1`, `B`, `It`, `Is`, `Ta`, `Vp`, `Tg`, `O`, `E`, `Co`, `Cl`).
    public static func abbreviate(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let digits = trimmed.filter(\.isNumber)

        if lower.hasPrefix("count") || lower.contains("count off") || lower.contains("count in") || lower == "cnt" || lower.hasPrefix("cnt") || lower == "co" {
            return "Co"
        }
        if lower.hasPrefix("click") || lower == "cl" {
            return "Cl"
        }
        if lower.hasPrefix("intro") || lower == "in" || (lower.hasPrefix("in") && !lower.hasPrefix("inst") && !lower.hasPrefix("inter")) || lower == "i" {
            return digits.isEmpty ? "I" : "I\(digits)"
        }
        if lower.hasPrefix("turnaround") || lower.hasPrefix("turn around") || lower == "ta" || lower.hasPrefix("ta") {
            return digits.isEmpty ? "Ta" : "Ta\(digits)"
        }
        if lower.hasPrefix("interlude") || lower == "int" || (lower.hasPrefix("int") && !lower.hasPrefix("intro")) || lower == "it" || lower.hasPrefix("it") {
            return digits.isEmpty ? "It" : "It\(digits)"
        }
        if lower.hasPrefix("instrumental") || lower == "inst" || lower.hasPrefix("inst") || lower == "is" || lower.hasPrefix("is") {
            return digits.isEmpty ? "Is" : "Is\(digits)"
        }
        if lower.hasPrefix("vamp") || lower == "vmp" || lower.hasPrefix("vmp") || lower == "vp" || lower.hasPrefix("vp") {
            return digits.isEmpty ? "Vp" : "Vp\(digits)"
        }
        if lower.hasPrefix("tag") || lower == "tg" || lower.hasPrefix("tg") {
            return digits.isEmpty ? "Tg" : "Tg\(digits)"
        }
        if lower.hasPrefix("outro") || lower == "out" || lower.hasPrefix("out") || lower == "o" {
            return digits.isEmpty ? "O" : "O\(digits)"
        }
        if lower.hasPrefix("ending") || lower == "end" || lower.hasPrefix("end") || lower == "e" {
            return digits.isEmpty ? "E" : "E\(digits)"
        }
        if lower.hasPrefix("solo") || lower == "s" {
            return digits.isEmpty ? "S" : "S\(digits)"
        }
        if lower.hasPrefix("pre-chorus") || lower.hasPrefix("pre chorus") || lower.hasPrefix("prechorus") || lower.hasPrefix("pre") || lower == "pc" || lower.hasPrefix("pc") {
            return digits.isEmpty ? "Pc" : "Pc\(digits)"
        }
        if lower.hasPrefix("post-chorus") || lower.hasPrefix("post chorus") || lower.hasPrefix("postchorus") || lower.hasPrefix("post") || lower == "po" || lower.hasPrefix("po") {
            return digits.isEmpty ? "Po" : "Po\(digits)"
        }
        if lower.hasPrefix("chorus") || lower == "c" || (lower.hasPrefix("c") && !digits.isEmpty && trimmed.count <= 3) {
            return digits.isEmpty ? "C" : "C\(digits)"
        }
        if lower.hasPrefix("verse") || lower == "v" || (lower.hasPrefix("v") && !digits.isEmpty && trimmed.count <= 3) {
            return digits.isEmpty ? "V" : "V\(digits)"
        }
        if lower.hasPrefix("bridge") || lower == "br" || lower.hasPrefix("br") || lower == "b" || (lower.hasPrefix("b") && !digits.isEmpty && trimmed.count <= 3) {
            return digits.isEmpty ? "B" : "B\(digits)"
        }
        if lower.hasPrefix("refrain") || lower == "rf" || lower.hasPrefix("rf") {
            return digits.isEmpty ? "Rf" : "Rf\(digits)"
        }
        if lower.hasPrefix("passage") || lower == "pa" || lower.hasPrefix("pa") {
            return digits.isEmpty ? "Pa" : "Pa\(digits)"
        }
        if trimmed.count <= 3 {
            return trimmed.capitalized
        }
        let prefixLetters = String(trimmed.prefix(2)).capitalized
        return digits.isEmpty ? prefixLetters : "\(prefixLetters)\(digits)"
    }

    public static func cleanHeaderName(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("[") && s.hasSuffix("]") && s.count >= 2 {
            s = String(s.dropFirst().dropLast())
        } else if s.hasPrefix("(") && s.hasSuffix(")") && s.count >= 2 {
            s = String(s.dropFirst().dropLast())
        }
        if s.hasSuffix(":") {
            s = String(s.dropLast())
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func looksLikeSectionHeader(_ raw: String) -> Bool {
        let cleaned = cleanHeaderName(raw)
        guard !cleaned.isEmpty, cleaned.count <= 48 else { return false }
        let lower = cleaned.lowercased()
        for prefix in knownHeaderPrefixes {
            if lower == prefix || lower.hasPrefix(prefix + " ") || lower.hasPrefix(prefix + "-") {
                return true
            }
            if lower.hasPrefix(prefix), lower.dropFirst(prefix.count).allSatisfy(\.isNumber) {
                return true
            }
        }
        // Short shorthand headers like `V1`, `C2`, `PC`, `B1`
        if cleaned.count <= 4,
           let first = lower.first,
           ["v", "c", "b", "i", "o", "e"].contains(String(first)),
           cleaned.dropFirst().allSatisfy(\.isNumber) {
            return true
        }
        return false
    }

    /// Normalizes a section name for fuzzy matching: strips parentheticals like `(Down)`, punctuation, and trailing numbers.
    public static func normalizedBaseName(_ raw: String) -> String {
        var working = cleanHeaderName(raw)
        // Strip parenthetical modifiers e.g. "Bridge (Down)" -> "Bridge"
        while let open = working.firstIndex(of: "("),
              let close = working[open...].firstIndex(of: ")") {
            working.removeSubrange(open...close)
        }
        working = working
            .lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // Strip trailing single-letter variant suffix when preceded by a digit (e.g. "chorus 1a" -> "chorus 1")
        if working.count >= 2,
           let last = working.last, last.isLetter,
           working.dropLast().last?.isNumber == true {
            working.removeLast()
        }
        // Strip trailing digits & spaces e.g. "chorus 2" -> "chorus"
        while let last = working.last, last.isNumber || last.isWhitespace {
            working.removeLast()
        }
        return working
    }
}

/// Maps PeanutButter's live arrangement sections to canonical `ChartSection` blocks.
public enum SectionMapper {
    public static func resolve(
        arrangementSections: [ArrangementSectionRef],
        chart: SongChart
    ) -> [ResolvedChartSection] {
        let chartById = Dictionary(uniqueKeysWithValues: chart.sections.map { ($0.id, $0) })
        var occurrenceCounts: [String: Int] = [:]

        func pickOccurrence(key: String, candidates: [ChartSection]) -> ChartSection? {
            guard !candidates.isEmpty else { return nil }
            let idx = occurrenceCounts[key, default: 0]
            occurrenceCounts[key] = idx + 1
            return candidates[min(idx, candidates.count - 1)]
        }

        return arrangementSections.map { arrSec in
            // 1. Explicit ID binding
            if let binding = chart.sectionBindings.first(where: { $0.arrangementSectionId == arrSec.id }),
               let target = chartById[binding.chartSectionId] {
                return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .explicitId)
            }

            // 2. Explicit name binding
            let arrNormExact = normalizeExact(arrSec.name)
            if let binding = chart.sectionBindings.first(where: { normalizeExact($0.arrangementSectionName) == arrNormExact }),
               let target = chartById[binding.chartSectionId] {
                return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .explicitName)
            }

            // 3. Exact normalized name match (occurrence-aware for duplicate section names)
            let exactMatches = chart.sections.filter { normalizeExact($0.name) == arrNormExact }
            if let target = pickOccurrence(key: "exact:\(arrNormExact)", candidates: exactMatches) {
                return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .exactName)
            }

            // 4. Base-name match (`Chorus 2` -> `Chorus`, `Bridge (Down)` -> `Bridge`)
            let arrBase = SectionAbbreviation.normalizedBaseName(arrSec.name)
            if !arrBase.isEmpty {
                let baseMatches = chart.sections.filter { SectionAbbreviation.normalizedBaseName($0.name) == arrBase }
                if let target = pickOccurrence(key: "base:\(arrBase)", candidates: baseMatches) {
                    return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .baseName)
                }
            }

            // 5. Abbreviation match (`C2` -> `C` or `C1`)
            let arrAbbr = arrSec.abbreviation.lowercased()
            let arrAbbrBase = arrAbbr.filter { !$0.isNumber }
            let abbrMatches = chart.sections.filter { $0.abbreviation.lowercased() == arrAbbr }
            if let target = pickOccurrence(key: "abbr:\(arrAbbr)", candidates: abbrMatches) {
                return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .abbreviation)
            }
            if !arrAbbrBase.isEmpty {
                let abbrBaseMatches = chart.sections.filter { $0.abbreviation.lowercased().filter { !$0.isNumber } == arrAbbrBase }
                if let target = pickOccurrence(key: "abbrBase:\(arrAbbrBase)", candidates: abbrBaseMatches) {
                    return ResolvedChartSection(arrangementSection: arrSec, chartSection: target, matchReason: .abbreviation)
                }
            }

            // 6. Unbound (e.g. `Count In`, `Click Section`, or unmapped section)
            return ResolvedChartSection(arrangementSection: arrSec, chartSection: nil, matchReason: .unbound)
        }
    }

    public static func groupConsecutive(_ resolved: [ResolvedChartSection]) -> [GroupedChartSection] {
        var groups: [GroupedChartSection] = []
        for item in resolved {
            if let last = groups.last,
               let lastChartId = last.chartSection?.id,
               let curChartId = item.chartSection?.id,
               lastChartId == curChartId {
                groups[groups.count - 1] = GroupedChartSection(
                    arrangementSections: last.arrangementSections + [item.arrangementSection],
                    chartSection: last.chartSection,
                    matchReason: last.matchReason
                )
            } else {
                groups.append(
                    GroupedChartSection(
                        arrangementSections: [item.arrangementSection],
                        chartSection: item.chartSection,
                        matchReason: item.matchReason
                    )
                )
            }
        }
        return groups
    }

    private static func normalizeExact(_ raw: String) -> String {
        SectionAbbreviation.cleanHeaderName(raw)
            .lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
