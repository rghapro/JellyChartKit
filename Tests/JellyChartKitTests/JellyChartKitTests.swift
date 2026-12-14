import XCTest
@testable import JellyChartKit

final class JellyChartKitTests: XCTestCase {
    // MARK: - MusicalKey

    func testMusicalKeyParsingAndDisplay() {
        XCTAssertEqual(MusicalKey(parsing: "G")?.displayName, "G")
        XCTAssertEqual(MusicalKey(parsing: "F#m")?.displayName, "F#m")
        XCTAssertEqual(MusicalKey(parsing: "Bb minor")?.displayName, "Bbm")
        XCTAssertEqual(MusicalKey(parsing: "Key of Eb")?.displayName, "Eb")
        XCTAssertNil(MusicalKey(parsing: "—"))
        XCTAssertNil(MusicalKey(parsing: ""))
    }

    func testMusicalKeyTranspositionAndAccidentalAutoSelection() {
        let g = MusicalKey(parsing: "G")!
        XCTAssertEqual(g.shouldUseFlats, false)
        XCTAssertEqual(g.transposed(bySemitones: 2).displayName, "A")
        XCTAssertEqual(g.transposed(bySemitones: 1).displayName, "Ab")
        XCTAssertEqual(g.transposed(bySemitones: -2).displayName, "F")
        XCTAssertEqual(g.transposed(bySemitones: -2).shouldUseFlats, true)
    }

    // MARK: - ChordParser & ChordFormatter

    func testChordParserAcceptsChordsAndRejectsProse() {
        XCTAssertNotNil(ChordParser.parse("G"))
        XCTAssertNotNil(ChordParser.parse("G/B"))
        XCTAssertNotNil(ChordParser.parse("F#m7b5"))
        XCTAssertNotNil(ChordParser.parse("Cmaj7"))
        XCTAssertNotNil(ChordParser.parse("Gsus4"))
        XCTAssertNotNil(ChordParser.parse("Aadd9"))
        XCTAssertNotNil(ChordParser.parse("D2"))

        XCTAssertNil(ChordParser.parse("Amazing"))
        XCTAssertNil(ChordParser.parse("mighty"))
        XCTAssertNil(ChordParser.parse("fortress"))
        XCTAssertNil(ChordParser.parse("Grace"))
        XCTAssertNil(ChordParser.parse("And"))
    }

    func testChordTranspositionAndCapo() {
        let keyG = MusicalKey(parsing: "G")!
        let keyA = MusicalKey(parsing: "A")!

        // Song transposed G -> A (+2 semitones), no capo
        XCTAssertEqual(ChordFormatter.formatToken("G", fromKey: keyG, toKey: keyA), "A")
        XCTAssertEqual(ChordFormatter.formatToken("G/B", fromKey: keyG, toKey: keyA), "A/C#")
        XCTAssertEqual(ChordFormatter.formatToken("Em7", fromKey: keyG, toKey: keyA), "F#m7")

        // Song in A, acoustic player with Capo 2 plays G shapes
        XCTAssertEqual(ChordFormatter.formatToken("A", fromKey: keyA, toKey: keyA, capo: 2), "G")
        XCTAssertEqual(ChordFormatter.formatToken("A/C#", fromKey: keyA, toKey: keyA, capo: 2), "G/B")
        XCTAssertEqual(ChordFormatter.formatToken("F#m7", fromKey: keyA, toKey: keyA, capo: 2), "Em7")

        // Song in Bb, Capo 3 plays G shapes
        let keyBb = MusicalKey(parsing: "Bb")!
        XCTAssertEqual(ChordFormatter.formatToken("Bb", fromKey: keyBb, toKey: keyBb, capo: 3), "G")
        XCTAssertEqual(ChordFormatter.formatToken("Eb", fromKey: keyBb, toKey: keyBb, capo: 3), "C")
    }

    func testNashvilleNumberSystemMajorAndMinor() {
        let keyG = MusicalKey(parsing: "G")!
        let keyA = MusicalKey(parsing: "A")!

        XCTAssertEqual(ChordFormatter.formatToken("G", fromKey: keyG, toKey: keyA, notation: .nashvilleNumbers), "1")
        XCTAssertEqual(ChordFormatter.formatToken("G/B", fromKey: keyG, toKey: keyA, notation: .nashvilleNumbers), "1/3")
        XCTAssertEqual(ChordFormatter.formatToken("C", fromKey: keyG, toKey: keyA, notation: .nashvilleNumbers), "4")
        XCTAssertEqual(ChordFormatter.formatToken("Em7", fromKey: keyG, toKey: keyA, capo: 2, notation: .nashvilleNumbers), "6m7")
        XCTAssertEqual(ChordFormatter.formatToken("F", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "b7")

        let keyAm = MusicalKey(parsing: "Am")!
        XCTAssertEqual(ChordFormatter.formatToken("Am", fromKey: keyAm, toKey: keyAm, notation: .nashvilleNumbers), "1m")
        XCTAssertEqual(ChordFormatter.formatToken("F", fromKey: keyAm, toKey: keyAm, notation: .nashvilleNumbers), "6")
        XCTAssertEqual(ChordFormatter.formatToken("G", fromKey: keyAm, toKey: keyAm, notation: .nashvilleNumbers), "7")
    }

    func testNashvilleFormattedChordParts() {
        let keyG = MusicalKey(parsing: "G")!

        let d7 = ChordFormatter.formatTokenParts("D7", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(d7, FormattedChord(root: "5", quality: "7", bass: nil, isNashville: true))
        XCTAssertEqual(d7?.nashvilleBaselineQuality, "")
        XCTAssertEqual(d7?.nashvilleSuperscriptQuality, "7")

        let d7Slash = ChordFormatter.formatTokenParts("D7/F#", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(d7Slash, FormattedChord(root: "5", quality: "7", bass: "7", isNashville: true))
        XCTAssertEqual(d7Slash?.nashvilleBaselineQuality, "")
        XCTAssertEqual(d7Slash?.nashvilleSuperscriptQuality, "7")

        let c2 = ChordFormatter.formatTokenParts("C2", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(c2?.root, "4")
        XCTAssertEqual(c2?.nashvilleBaselineQuality, "")
        XCTAssertEqual(c2?.nashvilleSuperscriptQuality, "2")

        let em = ChordFormatter.formatTokenParts("Em", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(em?.root, "6")
        XCTAssertEqual(em?.nashvilleBaselineQuality, "m")
        XCTAssertEqual(em?.nashvilleSuperscriptQuality, "")

        let em7 = ChordFormatter.formatTokenParts("Em7", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(em7?.root, "6")
        XCTAssertEqual(em7?.nashvilleBaselineQuality, "m")
        XCTAssertEqual(em7?.nashvilleSuperscriptQuality, "7")

        let gmaj7 = ChordFormatter.formatTokenParts("Gmaj7", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(gmaj7?.root, "1")
        XCTAssertEqual(gmaj7?.nashvilleBaselineQuality, "")
        XCTAssertEqual(gmaj7?.nashvilleSuperscriptQuality, "maj7")

        let dsus4 = ChordFormatter.formatTokenParts("Dsus4", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(dsus4?.root, "5")
        XCTAssertEqual(dsus4?.nashvilleBaselineQuality, "")
        XCTAssertEqual(dsus4?.nashvilleSuperscriptQuality, "sus4")

        let d7Chords = ChordFormatter.formatTokenParts("D7", fromKey: keyG, toKey: keyG, notation: .chords)
        XCTAssertEqual(d7Chords, FormattedChord(root: "D", quality: "7", bass: nil, isNashville: false))
        XCTAssertEqual(d7Chords?.nashvilleSuperscriptQuality, "")
    }

    func testNashvilleMajorChordsOnNormallyMinorDegrees() {
        let keyG = MusicalKey(parsing: "G")!
        XCTAssertEqual(ChordFormatter.formatToken("A", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "2maj")
        XCTAssertEqual(ChordFormatter.formatToken("B", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "3maj")
        XCTAssertEqual(ChordFormatter.formatToken("E", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "6maj")
        XCTAssertEqual(ChordFormatter.formatToken("E/G#", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "6maj/b2")
        XCTAssertEqual(ChordFormatter.formatToken("G", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "1")
        XCTAssertEqual(ChordFormatter.formatToken("C", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "4")
        XCTAssertEqual(ChordFormatter.formatToken("D", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "5")
        XCTAssertEqual(ChordFormatter.formatToken("Em", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers), "6m")

        let eMajor = ChordFormatter.formatTokenParts("E", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(eMajor, FormattedChord(root: "6", quality: "maj", bass: nil, isNashville: true))
        XCTAssertEqual(eMajor?.nashvilleBaselineQuality, "maj")
        XCTAssertEqual(eMajor?.nashvilleSuperscriptQuality, "")

        let e7 = ChordFormatter.formatTokenParts("E7", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(e7?.root, "6")
        XCTAssertEqual(e7?.nashvilleBaselineQuality, "")
        XCTAssertEqual(e7?.nashvilleSuperscriptQuality, "7")

        let emaj7 = ChordFormatter.formatTokenParts("Emaj7", fromKey: keyG, toKey: keyG, notation: .nashvilleNumbers)
        XCTAssertEqual(emaj7?.root, "6")
        XCTAssertEqual(emaj7?.nashvilleBaselineQuality, "")
        XCTAssertEqual(emaj7?.nashvilleSuperscriptQuality, "maj7")

        let keyEm = MusicalKey(parsing: "Em")!
        XCTAssertEqual(ChordFormatter.formatToken("E", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "1maj")
        XCTAssertEqual(ChordFormatter.formatToken("A", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "4maj")
        XCTAssertEqual(ChordFormatter.formatToken("B", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "5maj")
        XCTAssertEqual(ChordFormatter.formatToken("Em", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "1m")
        XCTAssertEqual(ChordFormatter.formatToken("G", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "3")
        XCTAssertEqual(ChordFormatter.formatToken("C", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "6")
        XCTAssertEqual(ChordFormatter.formatToken("D", fromKey: keyEm, toKey: keyEm, notation: .nashvilleNumbers), "7")
    }

    // MARK: - ChordProParser & Serializer

    func testChordProFixtureParseAndRoundTrip() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "chordpro_sample", withExtension: "cho", subdirectory: "Fixtures"))
        let text = try String(contentsOf: url, encoding: .utf8)
        let chart = ChordProParser.parse(text)

        XCTAssertEqual(chart.title, "Amazing Grace")
        XCTAssertEqual(chart.artist, "John Newton")
        XCTAssertEqual(chart.baseKey, "G")
        XCTAssertEqual(chart.sections.map(\.name), ["Intro", "Verse 1", "Chorus", "Bridge"])
        XCTAssertEqual(chart.sections[0].lines.first?.kind, .chordsOnly)
        XCTAssertEqual(chart.sections[1].lines.first?.kind, .lyricAndChords)
        XCTAssertEqual(chart.sections[3].lines.first?.kind, .comment)
        XCTAssertEqual(chart.revisionHash.count, 64)

        let serialized = ChordProSerializer.serialize(chart)
        let reparsed = ChordProParser.parse(serialized)
        XCTAssertEqual(reparsed.title, chart.title)
        XCTAssertEqual(reparsed.artist, chart.artist)
        XCTAssertEqual(reparsed.baseKey, chart.baseKey)
        XCTAssertEqual(reparsed.sections.map(\.name), chart.sections.map(\.name))
    }

    // MARK: - PlainTextChartParser

    func testPlainTextFixtureAndAmightyFortressSafety() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "plaintext_sample", withExtension: "txt", subdirectory: "Fixtures"))
        let text = try String(contentsOf: url, encoding: .utf8)
        let chart = PlainTextChartParser.parse(text)

        XCTAssertEqual(chart.title, "A Mighty Fortress")
        XCTAssertEqual(chart.artist, "Martin Luther")
        XCTAssertEqual(chart.baseKey, "D")
        XCTAssertEqual(chart.sections.map(\.name), ["Verse 1", "Chorus"])

        let verseLine = chart.sections[0].lines[0]
        XCTAssertEqual(verseLine.kind, .lyricAndChords)
        XCTAssertEqual(verseLine.plainLyrics, "A mighty fortress is our God")
        XCTAssertEqual(verseLine.segments.compactMap(\.chord), ["D", "A", "Bm", "F#m"])

        // Ensure a prose line starting with "A " is never mistaken for a chord-only line
        XCTAssertFalse(PlainTextChartParser.isChordOnlyLine("A mighty fortress is our God"))
        XCTAssertTrue(PlainTextChartParser.isChordOnlyLine("D    A/C#   Bm7   G"))
    }

    // MARK: - SectionMapper

    func testSectionMapperBindingsAndFuzzyMatching() {
        let chorusId = UUID()
        let verse1Id = UUID()
        let bridgeId = UUID()

        let chart = SongChart(
            title: "Test",
            baseKey: "G",
            sections: [
                ChartSection(id: verse1Id, name: "Verse 1", abbreviation: "V1"),
                ChartSection(id: chorusId, name: "Chorus", abbreviation: "C"),
                ChartSection(id: bridgeId, name: "Bridge", abbreviation: "B")
            ]
        )

        let countInId = UUID()
        let arrangement = [
            ArrangementSectionRef(id: countInId, name: "Count In", abbreviation: "Co"),
            ArrangementSectionRef(name: "Verse 1", abbreviation: "V1"),
            ArrangementSectionRef(name: "Chorus 1", abbreviation: "C1"),
            ArrangementSectionRef(name: "Chorus 2", abbreviation: "C2"),
            ArrangementSectionRef(name: "Bridge (Down)", abbreviation: "B")
        ]

        let resolved = SectionMapper.resolve(arrangementSections: arrangement, chart: chart)
        XCTAssertEqual(resolved.count, 5)
        XCTAssertNil(resolved[0].chartSection)
        XCTAssertEqual(resolved[0].matchReason, .unbound)

        XCTAssertEqual(resolved[1].chartSection?.id, verse1Id)
        XCTAssertEqual(resolved[1].matchReason, .exactName)

        XCTAssertEqual(resolved[2].chartSection?.id, chorusId)
        XCTAssertEqual(resolved[2].matchReason, .baseName)

        XCTAssertEqual(resolved[3].chartSection?.id, chorusId)
        XCTAssertEqual(resolved[3].matchReason, .baseName)

        XCTAssertEqual(resolved[4].chartSection?.id, bridgeId)
        XCTAssertEqual(resolved[4].matchReason, .baseName)

        // Explicit ID binding overrides normal matching
        var customChart = chart
        customChart.sectionBindings = [
            SectionBinding(arrangementSectionId: countInId, arrangementSectionName: "Count In", chartSectionId: verse1Id)
        ]
        let resolvedWithBinding = SectionMapper.resolve(arrangementSections: arrangement, chart: customChart)
        XCTAssertEqual(resolvedWithBinding[0].chartSection?.id, verse1Id)
        XCTAssertEqual(resolvedWithBinding[0].matchReason, .explicitId)
    }

    func testTrimmedAndSplitSectionSlicing() {
        let chorusId = UUID()
        let lines = (1...4).map { idx in
            ChartLine(kind: .lyricsOnly, segments: [ChordLyricSegment(lyric: "Line \(idx)")])
        }
        let chorus = ChartSection(id: chorusId, name: "Chorus", lines: lines)
        let explicitId = UUID()
        let chart = SongChart(
            title: "Test",
            baseKey: "C",
            sections: [chorus],
            sectionBindings: [
                SectionBinding(arrangementSectionId: explicitId, arrangementSectionName: "Chorus", chartSectionId: chorusId, startLineIndex: 2, endLineIndex: 3)
            ]
        )

        // 1. Split chorus (0..0.5 + 0.5..1.0) produces two separate cards instead of x2
        let splitArr = [
            ArrangementSectionRef(name: "Chorus", trimStartFraction: 0.0, trimEndFraction: 0.5),
            ArrangementSectionRef(name: "Chorus", trimStartFraction: 0.5, trimEndFraction: 1.0)
        ]
        let splitGrouped = SectionMapper.groupConsecutive(SectionMapper.resolve(arrangementSections: splitArr, chart: chart))
        XCTAssertEqual(splitGrouped.count, 2)
        XCTAssertEqual(splitGrouped[0].sliceLabel, "1ST HALF")
        XCTAssertEqual(splitGrouped[0].chartSection?.lines.map(\.plainLyrics), ["Line 1", "Line 2"])
        XCTAssertEqual(splitGrouped[1].sliceLabel, "2ND HALF")
        XCTAssertEqual(splitGrouped[1].chartSection?.lines.map(\.plainLyrics), ["Line 3", "Line 4"])

        // 2. Full chorus + trimmed half chorus stays separate
        let fullPlusHalf = [
            ArrangementSectionRef(name: "Chorus"),
            ArrangementSectionRef(name: "Chorus", trimStartFraction: 0.0, trimEndFraction: 0.5)
        ]
        let fullPlusHalfGrouped = SectionMapper.groupConsecutive(SectionMapper.resolve(arrangementSections: fullPlusHalf, chart: chart))
        XCTAssertEqual(fullPlusHalfGrouped.count, 2)
        XCTAssertNil(fullPlusHalfGrouped[0].sliceLabel)
        XCTAssertEqual(fullPlusHalfGrouped[0].chartSection?.lines.count, 4)
        XCTAssertEqual(fullPlusHalfGrouped[1].sliceLabel, "1ST HALF")
        XCTAssertEqual(fullPlusHalfGrouped[1].chartSection?.lines.count, 2)

        // 3. Explicit binding line-range overrides trim fractions
        let overrideArr = [
            ArrangementSectionRef(id: explicitId, name: "Chorus", trimStartFraction: 0.0, trimEndFraction: 0.5)
        ]
        let overrideResolved = SectionMapper.resolve(arrangementSections: overrideArr, chart: chart)
        XCTAssertEqual(overrideResolved[0].sliceLabel, "LINES 3–4")
        XCTAssertEqual(overrideResolved[0].chartSection?.lines.map(\.plainLyrics), ["Line 3", "Line 4"])

        // 4. Two full choruses still collapse into x2
        let twoFull = [
            ArrangementSectionRef(name: "Chorus"),
            ArrangementSectionRef(name: "Chorus")
        ]
        let twoFullGrouped = SectionMapper.groupConsecutive(SectionMapper.resolve(arrangementSections: twoFull, chart: chart))
        XCTAssertEqual(twoFullGrouped.count, 1)
        XCTAssertEqual(twoFullGrouped[0].spanCount, 2)

        // 5. Audio-frame jitter around 0.5 rounds cleanly to exact 2-line halves
        let jitterArr = [
            ArrangementSectionRef(name: "Chorus", trimStartFraction: 0.0, trimEndFraction: 0.5000010416644965),
            ArrangementSectionRef(name: "Chorus", trimStartFraction: 0.4999989583355037, trimEndFraction: 1.0)
        ]
        let jitterGrouped = SectionMapper.groupConsecutive(SectionMapper.resolve(arrangementSections: jitterArr, chart: chart))
        XCTAssertEqual(jitterGrouped.count, 2)
        XCTAssertEqual(jitterGrouped[0].chartSection?.lines.map(\.plainLyrics), ["Line 1", "Line 2"])
        XCTAssertEqual(jitterGrouped[1].chartSection?.lines.map(\.plainLyrics), ["Line 3", "Line 4"])
    }

    func testChordProUnclosedBracketDoesNotHang() {
        let singleUnclosed = ChordProParser.parse("[G")
        XCTAssertEqual(singleUnclosed.sections.first?.lines.first?.kind, .lyricsOnly)
        XCTAssertEqual(singleUnclosed.sections.first?.lines.first?.segments.first?.lyric, "[G")

        let partialChordAfterValid = ChordProParser.parse("[G]Hello [C")
        let line = partialChordAfterValid.sections.first?.lines.first
        XCTAssertEqual(line?.kind, .lyricAndChords)
        XCTAssertEqual(line?.segments.first?.chord, "G")
        XCTAssertEqual(line?.segments.last?.lyric, "[C")

        let unclosedHeaderAndInline = ChordProParser.parse("[Verse 1\n[G]Amazing [")
        let secondLine = unclosedHeaderAndInline.sections.first?.lines.last
        XCTAssertEqual(secondLine?.kind, .lyricAndChords)
        XCTAssertEqual(secondLine?.segments.first?.chord, "G")
        XCTAssertEqual(secondLine?.segments.last?.lyric, "[")
    }

    // MARK: - Sync Protocol Golden Fixture

    func testSyncProtocolGoldenFixtureRoundTrip() throws {
        struct FixtureEnvelope: Codable, Equatable {
            let hello: ChartClientHello
            let welcome: ChartServerWelcome
            let events: [ChartSyncEvent]
        }

        let url = try XCTUnwrap(Bundle.module.url(forResource: "sync_events_v1", withExtension: "json", subdirectory: "Fixtures"))
        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(FixtureEnvelope.self, from: data)

        XCTAssertEqual(decoded.hello.role, .charts)
        XCTAssertEqual(decoded.welcome.protocolVersion, ChartSyncProtocolVersion)
        XCTAssertEqual(decoded.events.count, 13)

        let reencoded = try JSONEncoder().encode(decoded)
        let redecoded = try JSONDecoder().decode(FixtureEnvelope.self, from: reencoded)
        XCTAssertEqual(redecoded, decoded)
    }

    func testChartSetlistSongSummarySkipInChartsBackwardsCompatibility() throws {
        let id = UUID()
        let legacyJSON = """
        {
            "songId": "\(id.uuidString)",
            "title": "Preservice Countdown",
            "artist": "Church",
            "bpm": 120,
            "originalKey": "C",
            "effectiveKey": "C",
            "transposeSemitones": 0,
            "timeSignatureNumerator": 4,
            "timeSignatureDenominator": 4,
            "sections": [],
            "directionalCues": [],
            "hasPdf": false
        }
        """
        let legacyData = try XCTUnwrap(legacyJSON.data(using: .utf8))
        let legacyDecoded = try JSONDecoder().decode(ChartSetlistSongSummary.self, from: legacyData)
        XCTAssertFalse(legacyDecoded.skipInCharts)

        let skippedSummary = ChartSetlistSongSummary(
            songId: id,
            title: "Preservice Countdown",
            artist: "Church",
            bpm: 120,
            originalKey: "C",
            effectiveKey: "C",
            transposeSemitones: 0,
            skipInCharts: true
        )
        let encoded = try JSONEncoder().encode(skippedSummary)
        let redecoded = try JSONDecoder().decode(ChartSetlistSongSummary.self, from: encoded)
        XCTAssertTrue(redecoded.skipInCharts)
    }

    func testSectionMapperOccurrenceAwareMatchingForDuplicateNames() {
        let refrainA = ChartSection(
            name: "Refrain",
            lines: [ChartLine(kind: .lyricsOnly, segments: [ChordLyricSegment(lyric: "First refrain lyrics")])]
        )
        let refrainB = ChartSection(
            name: "Refrain",
            lines: [ChartLine(kind: .lyricsOnly, segments: [ChordLyricSegment(lyric: "Second refrain lyrics")])]
        )
        let chart = SongChart(title: "Test", baseKey: "C", sections: [refrainA, refrainB])

        let r1 = ArrangementSectionRef(name: "Refrain")
        let r2 = ArrangementSectionRef(name: "Refrain")
        let r3 = ArrangementSectionRef(name: "Refrain")

        let resolved = SectionMapper.resolve(arrangementSections: [r1, r2, r3], chart: chart)
        XCTAssertEqual(resolved.count, 3)
        XCTAssertEqual(resolved[0].chartSection?.id, refrainA.id)
        XCTAssertEqual(resolved[1].chartSection?.id, refrainB.id)
        XCTAssertEqual(resolved[2].chartSection?.id, refrainB.id)
    }

    func testSectionMapperGroupsConsecutiveIdenticalChartSections() {
        let refrain = ChartSection(name: "Refrain")
        let verse1 = ChartSection(name: "Verse 1")
        let chart = SongChart(title: "Test", baseKey: "C", sections: [refrain, verse1])

        let r1 = ArrangementSectionRef(name: "Refrain")
        let r2 = ArrangementSectionRef(name: "Refrain")
        let v1 = ArrangementSectionRef(name: "Verse 1")
        let r3 = ArrangementSectionRef(name: "Refrain")

        let resolved = SectionMapper.resolve(arrangementSections: [r1, r2, v1, r3], chart: chart)
        let grouped = SectionMapper.groupConsecutive(resolved)

        XCTAssertEqual(grouped.count, 3)
        XCTAssertEqual(grouped[0].spanCount, 2)
        XCTAssertTrue(grouped[0].contains(arrangementSectionId: r1.id))
        XCTAssertTrue(grouped[0].contains(arrangementSectionId: r2.id))
        XCTAssertEqual(grouped[0].activePartIndex(for: r1.id), 0)
        XCTAssertEqual(grouped[0].activePartIndex(for: r2.id), 1)
        XCTAssertNil(grouped[0].activePartIndex(for: v1.id))

        XCTAssertEqual(grouped[1].spanCount, 1)
        XCTAssertEqual(grouped[1].chartSection?.id, verse1.id)

        XCTAssertEqual(grouped[2].spanCount, 1)
        XCTAssertEqual(grouped[2].chartSection?.id, refrain.id)
    }

    func testChartSetlistSongSummaryTransitionFieldsBackwardsCompatibility() throws {
        let id = UUID()
        let legacyJSON = """
        {
            "songId": "\(id.uuidString)",
            "title": "Song 1",
            "artist": "Band",
            "bpm": 120,
            "originalKey": "C",
            "effectiveKey": "C",
            "transposeSemitones": 0
        }
        """
        let legacyData = try XCTUnwrap(legacyJSON.data(using: .utf8))
        let legacyDecoded = try JSONDecoder().decode(ChartSetlistSongSummary.self, from: legacyData)
        XCTAssertNil(legacyDecoded.transitionType)
        XCTAssertNil(legacyDecoded.transitionStartTime)

        let withTransition = ChartSetlistSongSummary(
            songId: id,
            title: "Song 1",
            artist: "Band",
            bpm: 120,
            originalKey: "C",
            effectiveKey: "C",
            transposeSemitones: 0,
            transitionType: "overlap",
            transitionStartTime: 184.5
        )
        let encoded = try JSONEncoder().encode(withTransition)
        let redecoded = try JSONDecoder().decode(ChartSetlistSongSummary.self, from: encoded)
        XCTAssertEqual(redecoded.transitionType, "overlap")
        XCTAssertEqual(redecoded.transitionStartTime, 184.5)
    }

    func testSongSelectAllHailKingJesusChordProAndSectionMapping() {
        let chordPro = """
        {title: All Hail King Jesus}
        {artist: Jeremy Riddle, Peter Mattis, Ran Jackson, Steffany Gretzinger}
        {subtitle: (based on the recording by Jeremy Riddle)}
        {key: C}
        {tempo: 74}
        {time: 4/4}
        {ccli_license: 915716}
        {ccli: 7097216}
        {copyright: 2017 Jeremy Riddle Music Designee | Richmond Park Publishing | Bethel Music Publishing}
        {footer: For use solely with the SongSelect® Terms of Use. All rights reserved. www.ccli.com}

        {comment: Verse 1}
        [C]  There was a moment when the lights went out

        {comment: Verse 2}
        [C]  There on a cross they made for sinners

        {comment: Pre-Chorus 1}
        For the [Dm]earth be - [Am]gan to [G]shake

        {comment: Chorus 1A}
        [C]  All hail King [Csus]Jesus

        {comment: Turnaround}
        [|] [C]              [|] [Csus]          [|] [C]              [|] [Csus]          [|] 

        {comment: Verse 3}
        [C]  There was a moment when the sky lit up

        {comment: Pre-Chorus 2}
        For in a [Dm]dark  [Am]cold   [G]tomb

        {comment: Chorus 1B}
        [Am]  All hail King [F]Jesus

        {comment: Instrumental}
        [|][G]    [Am]    [|][F] [.] [C]  [C/E] [|][G]    [Am]    [|][F] [.] [C]  [C/E] [|] 

        {comment: Bridge}
        Lift [N.C.]up your shout let us join with all of Heaven

        {comment: Chorus 1a}
        [C]  All hail King [Csus]Jesus

        {comment: Turnaround}
        [|] [C]              [|] [Csus]          [|] [C]              [|] [Csus]          [|]

        {comment: Chorus 2}
        [C]  All hail King [Csus]Jesus

        {comment: Chorus 1c}
        [F]  All hail King [G]Jesus

        {comment: Outro}
        [||:] [F]              [|] [G]              [|] [Am]             [|] [C/E]            [:||]


        CCLI Song # 7097216
        © 2017 Jeremy Riddle Music Designee | Richmond Park Publishing | Bethel Music Publishing
        For use solely with the SongSelect® Terms of Use. All rights reserved. www.ccli.com
        CCLI License # 915716
        """

        let chart = ChordProParser.parse(chordPro)
        XCTAssertEqual(chart.title, "All Hail King Jesus")
        XCTAssertEqual(chart.artist, "Jeremy Riddle, Peter Mattis, Ran Jackson, Steffany Gretzinger")
        XCTAssertEqual(chart.baseKey, "C")
        XCTAssertEqual(chart.sections.count, 15)

        let outro = chart.sections.last
        XCTAssertEqual(outro?.name, "Outro")
        XCTAssertEqual(outro?.lines.count, 1)
        XCTAssertEqual(outro?.lines.first?.kind, .chordsOnly)

        let turnaround = chart.sections[4]
        XCTAssertEqual(turnaround.name, "Turnaround")
        XCTAssertEqual(turnaround.lines.first?.kind, .chordsOnly)

        // [N.C.] stays un-transposed
        let formattedNC = ChordFormatter.formatToken("N.C.", fromKey: MusicalKey(root: .c), toKey: MusicalKey(root: .d))
        XCTAssertEqual(formattedNC, "N.C.")

        // Variant suffix stripping in normalizedBaseName
        XCTAssertEqual(SectionAbbreviation.normalizedBaseName("Chorus 1A"), "chorus")
        XCTAssertEqual(SectionAbbreviation.normalizedBaseName("Chorus 1B"), "chorus")
        XCTAssertEqual(SectionAbbreviation.normalizedBaseName("Chorus 1c"), "chorus")

        let arrangement = [ArrangementSectionRef(name: "Chorus")]
        let resolved = SectionMapper.resolve(arrangementSections: arrangement, chart: chart)
        XCTAssertEqual(resolved.first?.matchReason, .baseName)
        XCTAssertEqual(resolved.first?.chartSection?.name, "Chorus 1A")
    }

    func testMusicXmlAndMultiChartVariantsBackwardsCompatibility() throws {
        let songId = UUID()
        let variantId = UUID()
        let setlistId = UUID()

        // 1. Legacy SongChart JSON without MusicXML fields decodes cleanly
        let legacyChartJSON = """
        {
            "id": "\(songId.uuidString)",
            "title": "Legacy Song",
            "baseKey": "G",
            "sourceFormat": "structured",
            "sections": []
        }
        """
        let legacyChart = try JSONDecoder().decode(SongChart.self, from: Data(legacyChartJSON.utf8))
        XCTAssertEqual(legacyChart.sourceFormat, .structured)
        XCTAssertNil(legacyChart.musicXmlFilename)
        XCTAssertTrue(legacyChart.musicXmlSectionAnchors.isEmpty)
        XCTAssertTrue(legacyChart.hiddenPartIds.isEmpty)
        XCTAssertTrue(legacyChart.cutMeasures.isEmpty)
        XCTAssertFalse(legacyChart.revisionHash.isEmpty)

        // 2. MusicXML SongChart round-trips with anchors, hidden parts, and cuts
        let anchor = MusicXmlSectionAnchor(
            arrangementSectionId: UUID(),
            arrangementSectionName: "Chorus",
            startMeasure: 17,
            endMeasure: 24
        )
        let xmlChart = SongChart(
            id: variantId,
            title: "Main Theme",
            artist: "Band",
            baseKey: "E",
            sourceFormat: .musicXml,
            musicXmlFilename: "MainTheme.musicxml",
            musicXmlSectionAnchors: [anchor],
            hiddenPartIds: ["P3"],
            cutMeasures: [5, 6]
        )
        let xmlData = try JSONEncoder().encode(xmlChart)
        let decodedXmlChart = try JSONDecoder().decode(SongChart.self, from: xmlData)
        XCTAssertEqual(decodedXmlChart.sourceFormat, .musicXml)
        XCTAssertEqual(decodedXmlChart.musicXmlFilename, "MainTheme.musicxml")
        XCTAssertEqual(decodedXmlChart.musicXmlSectionAnchors, [anchor])
        XCTAssertEqual(decodedXmlChart.hiddenPartIds, ["P3"])
        XCTAssertEqual(decodedXmlChart.cutMeasures, [5, 6])
        XCTAssertEqual(decodedXmlChart.revisionHash, xmlChart.revisionHash)

        // 3. ChartVariantSummary + JellySetlistBundle round-trip & legacy decode
        let variant = ChartVariantSummary(
            id: variantId,
            name: "Piano",
            instrumentRole: .piano,
            sourceFormat: .musicXml,
            revisionHash: xmlChart.revisionHash,
            hasPdf: false,
            hasMusicXml: true,
            partNames: ["Piano", "Vocals"],
            isDefault: false
        )
        let summary = ChartSetlistSongSummary(
            songId: songId,
            title: "Main Theme",
            artist: "Band",
            bpm: 67.5,
            originalKey: "E",
            effectiveKey: "E",
            transposeSemitones: 0,
            chartVariants: [variant]
        )
        let bundle = JellySetlistBundle(
            setlistId: setlistId,
            setlistName: "Christmas Set",
            songs: [summary],
            charts: [songId.uuidString: legacyChart],
            variantCharts: [variantId.uuidString: xmlChart],
            variantMusicXml: [variantId.uuidString: "<score-partwise/>"]
        )
        let bundleData = try JSONEncoder().encode(bundle)
        let decodedBundle = try JSONDecoder().decode(JellySetlistBundle.self, from: bundleData)
        XCTAssertEqual(decodedBundle.songs.first?.chartVariants, [variant])
        XCTAssertEqual(decodedBundle.variantCharts?[variantId.uuidString], xmlChart)
        XCTAssertEqual(decodedBundle.variantMusicXml?[variantId.uuidString], "<score-partwise/>")
    }

    func testArrangementSectionRefStartBarAndBarCountRoundTripAndLegacyDecode() throws {
        let secId = UUID()
        let sec = ArrangementSectionRef(
            id: secId,
            name: "Chorus",
            startTime: 16.0,
            endTime: 32.0,
            startBar: 9,
            barCount: 8
        )
        let data = try JSONEncoder().encode(sec)
        let decoded = try JSONDecoder().decode(ArrangementSectionRef.self, from: data)
        XCTAssertEqual(decoded.startBar, 9)
        XCTAssertEqual(decoded.barCount, 8)

        let legacyJson = """
        {
          "id": "\(secId.uuidString)",
          "name": "Chorus",
          "abbreviation": "C"
        }
        """
        let legacyDecoded = try JSONDecoder().decode(ArrangementSectionRef.self, from: Data(legacyJson.utf8))
        XCTAssertNil(legacyDecoded.startBar)
        XCTAssertNil(legacyDecoded.barCount)
    }
}
