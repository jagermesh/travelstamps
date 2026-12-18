import Foundation
import Testing
@testable import RoampassCore

@Suite struct DetailsFactsTests {
    private func details(_ fields: String) throws -> PlaceDetails {
        try DetailsFixtures.record(fields)
    }

    @Test func summaryOnlyHasNoFacts() throws {
        let d = try details("\"summary\":\"Just text.\"")
        #expect(d.facts(unit: .metric).isEmpty)
        #expect(d.facts(unit: .imperial).isEmpty)
    }

    @Test func factsFollowFixedOrder() throws {
        let d = try details("""
        "email":"a@b.com","phone":"555","address":"1 Rd","unescoYear":1984,"annualVisitors":3000000,
        "elevationMeters":4000,"areaSquareKm":1234,"managedBy":"NPS","inceptionYear":1890
        """)
        let labels = d.facts(unit: .metric).map(\.label)
        // Fun-facts order (Area and Elevation now come before Managed by); the full order is pinned in DetailsFunFactsTests.
        #expect(labels == ["Established", "Area", "Elevation", "Managed by", "Annual visitors",
                           "UNESCO World Heritage", "Address", "Phone", "Email"])
    }

    @Test func onlyPresentFieldsProduceFacts() throws {
        let d = try details("\"managedBy\":\"NPS\",\"phone\":\"555\"")
        let facts = d.facts(unit: .metric)
        #expect(facts == [Fact(label: "Managed by", value: "NPS"), Fact(label: "Phone", value: "555")])
    }

    @Test func yearsHaveNoGroupingSeparator() throws {
        let d = try details("\"inceptionYear\":1890,\"unescoYear\":1984")
        let facts = d.facts(unit: .metric)
        #expect(facts.first { $0.label == "Established" }?.value == "1890")
        #expect(facts.first { $0.label == "UNESCO World Heritage" }?.value == "1984")
    }

    @Test func metricAreaIsGroupedWithUnit() throws {
        let d = try details("\"areaSquareKm\":1234")
        #expect(d.facts(unit: .metric) == [Fact(label: "Area", value: "1,234 km²")])
    }

    @Test func imperialAreaConvertsToSquareMilesAndRounds() throws {
        // 1234 km² = 476.46 mi²
        let d = try details("\"areaSquareKm\":1234")
        #expect(d.facts(unit: .imperial) == [Fact(label: "Area", value: "476 mi²")])
        let big = try details("\"areaSquareKm\":100")
        #expect(big.facts(unit: .imperial).first?.value == "39 mi²")
    }

    @Test func smallMetricAreaKeepsOneDecimal() throws {
        let d = try details("\"areaSquareKm\":2.5")
        #expect(d.facts(unit: .metric).first?.value == "2.5 km²")
    }

    @Test func largeAreaRoundsToWholeNumber() throws {
        let d = try details("\"areaSquareKm\":1234.4")
        #expect(d.facts(unit: .metric).first?.value == "1,234 km²")
    }

    @Test func metricAndImperialElevation() throws {
        let d = try details("\"elevationMeters\":4000")
        #expect(d.facts(unit: .metric) == [Fact(label: "Elevation", value: "4,000 m")])
        // 4000 m = 13123.36 ft
        #expect(d.facts(unit: .imperial) == [Fact(label: "Elevation", value: "13,123 ft")])
    }

    @Test func elevationRoundsToWholeNumbers() throws {
        let d = try details("\"elevationMeters\":100.4")
        #expect(d.facts(unit: .metric).first?.value == "100 m")
        // 100.4 m = 329.40 ft
        #expect(d.facts(unit: .imperial).first?.value == "329 ft")
    }

    @Test func visitorsAreGroupedAndUnitIndependent() throws {
        let d = try details("\"annualVisitors\":3000000")
        let expected = [Fact(label: "Annual visitors", value: "3,000,000")]
        #expect(d.facts(unit: .metric) == expected)
        #expect(d.facts(unit: .imperial) == expected)
    }

    @Test func zeroVisitorsStillShown() throws {
        let d = try details("\"annualVisitors\":0")
        #expect(d.facts(unit: .metric) == [Fact(label: "Annual visitors", value: "0")])
    }

    @Test func injectedLocaleControlsGrouping() throws {
        let d = try details("\"areaSquareKm\":1234,\"annualVisitors\":3000000")
        let de = d.facts(unit: .metric, locale: Locale(identifier: "de_DE"))
        #expect(de.first { $0.label == "Area" }?.value == "1.234 km²")
        #expect(de.first { $0.label == "Annual visitors" }?.value == "3.000.000")
        let us = d.facts(unit: .metric, locale: Locale(identifier: "en_US"))
        #expect(us.first { $0.label == "Area" }?.value == "1,234 km²")
    }

    @Test func defaultLocaleIsEnglishUS() throws {
        let d = try details("\"annualVisitors\":3000000")
        #expect(d.facts(unit: .metric) == d.facts(unit: .metric, locale: Locale(identifier: "en_US")))
    }

    @Test func noFactHasEmptyValue() throws {
        let d = try details("\"managedBy\":\"\",\"phone\":\"  \",\"address\":\"\",\"inceptionYear\":1900")
        for fact in d.facts(unit: .metric) {
            #expect(!fact.label.isEmpty)
            #expect(!fact.value.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        #expect(d.facts(unit: .metric) == [Fact(label: "Established", value: "1900")])
    }

    @Test func whitespaceOnlySummaryProducesNoFacts() throws {
        let d = try details("\"summary\":\"   \\n \"")
        #expect(d.facts(unit: .metric).isEmpty)
    }
}
