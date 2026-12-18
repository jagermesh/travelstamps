import Foundation
import Testing
@testable import RoampassCore

/// The "fun facts" rows of the place page: new optional PlaceDetails fields (population, BCE and coarse inception, opened year, naming, architecture,
/// sizes, nickname and motto) and the fixed row order. Every new key is additive and lenient: a wrong type or a blank text drops that one field only.
@Suite struct DetailsFunFactsTests {
    private func details(_ fields: String) throws -> PlaceDetails { try DetailsFixtures.record(fields) }

    private func value(_ label: String, _ fields: String, unit: MeasurementSystem = .metric, locale: Locale = Locale(identifier: "en_US")) throws -> String? {
        try details(fields).facts(unit: unit, locale: locale).first { $0.label == label }?.value
    }

    private func decode(_ json: String) throws -> PlaceDetails {
        try JSONDecoder().decode(PlaceDetails.self, from: Data(json.utf8))
    }

    // MARK: Order

    @Test func allRowsAppearInTheFixedOrder() throws {
        let d = try details("""
        "email":"a@b.com","phone":"555","address":"1 Rd","unescoYear":1984,"annualVisitors":3000000,"managedBy":"NPS",
        "highestPoint":"Mytikas","prominenceMeters":2355,"elevationMeters":2917,"areaSquareKm":191.4,"lengthMeters":2737,"floors":102,
        "heightMeters":324,"architecturalStyle":"Gothic","architect":"Eiffel","motto":"Justitia","nickname":"Chocolate City",
        "namedAfter":"George Washington","openedYear":1889,"inceptionYear":1790,"population":689545,"populationYear":2020
        """)
        #expect(d.facts(unit: .metric).map(\.label) == [
            "Population", "Established", "Opened", "Named after", "Nickname", "Motto", "Architect", "Style", "Height", "Floors", "Length", "Area",
            "Elevation", "Prominence", "Highest point", "Managed by", "Annual visitors", "UNESCO World Heritage", "Address", "Phone", "Email",
        ])
        #expect(d.facts(unit: .imperial).map(\.label) == d.facts(unit: .metric).map(\.label))
    }

    @Test func areaAndElevationNowPrecedeManagedBy() throws {
        let d = try details("\"managedBy\":\"NPS\",\"elevationMeters\":10,\"areaSquareKm\":5,\"inceptionYear\":1890")
        #expect(d.facts(unit: .metric).map(\.label) == ["Established", "Area", "Elevation", "Managed by"])
    }

    // MARK: Population

    @Test func populationShowsTheYearInBrackets() throws {
        #expect(try value("Population", "\"population\":278349,\"populationYear\":2020") == "278,349 (2020)")
        #expect(try value("Population", "\"population\":278349,\"populationYear\":2020", locale: Locale(identifier: "de_DE")) == "278.349 (2020)")
        // Unit independent.
        #expect(try value("Population", "\"population\":5,\"populationYear\":2001", unit: .imperial) == "5 (2001)")
    }

    @Test func aPopulationWithoutAYearIsHidden() throws {
        #expect(try value("Population", "\"population\":278349") == nil)
        #expect(try value("Population", "\"population\":278349,\"populationYear\":null") == nil)
        #expect(try value("Population", "\"population\":278349,\"populationYear\":\"2020\"") == nil)
        #expect(try value("Population", "\"populationYear\":2020") == nil)
    }

    @Test func aBadPopulationDropsOnlyThatField() throws {
        for bad in ["0", "-5", "\"many\"", "1.5", "null", "true"] {
            let d = try details("\"population\":\(bad),\"populationYear\":2020,\"managedBy\":\"NPS\",\"inceptionYear\":1900")
            #expect(d.facts(unit: .metric) == [Fact(label: "Established", value: "1900"), Fact(label: "Managed by", value: "NPS")], "population \(bad)")
        }
    }

    // MARK: Established and opened

    @Test func exactYearsKeepTheirOldBehaviour() throws {
        #expect(try value("Established", "\"inceptionYear\":1832") == "1832")
        #expect(try value("Established", "\"inceptionYear\":500") == "500")
        #expect(try value("Established", "\"inceptionYear\":1832,\"inceptionPrecision\":null") == "1832")
    }

    @Test func aBCEYearIsShownWithBC() throws {
        #expect(try value("Established", "\"inceptionYear\":-100") == "100 BC")
        #expect(try value("Established", "\"inceptionYear\":-2600") == "2600 BC", "no grouping separator in years")
        #expect(try value("Established", "\"inceptionYear\":-753") == "753 BC")
        #expect(try value("Established", "\"inceptionYear\":-1") == "1 BC")
    }

    @Test func thereIsNoYearZero() throws {
        // The catalog rejects the record (see theCatalogAcceptsBCEAndEarlyInceptionYears); a hand-built one shows no Established row.
        let d = try decode("{\"inceptionYear\":0,\"managedBy\":\"NPS\",\"sources\":[]}")
        #expect(d.facts(unit: .metric) == [Fact(label: "Managed by", value: "NPS")])
    }

    @Test func aCenturyPrecisionShowsTheOrdinalCentury() throws {
        // A year inside the century gives the century: 401...500 is the 5th century, 500 and 401 included, 501 is the 6th.
        func century(_ y: Int) throws -> String? { try value("Established", "\"inceptionYear\":\(y),\"inceptionPrecision\":\"century\"") }
        #expect(try century(450) == "5th century")
        #expect(try century(401) == "5th century")
        #expect(try century(500) == "5th century")
        #expect(try century(501) == "6th century")
        #expect(try century(1) == "1st century")
        #expect(try century(100) == "1st century")
        #expect(try century(101) == "2nd century")
        #expect(try century(250) == "3rd century")
        #expect(try century(350) == "4th century")
    }

    @Test func centuryOrdinalsFollowTheEnglishTeenAndUnitRules() throws {
        // The century number is ceil(year / 100) (Wikidata convention). Centuries past the 21st only exist before our era.
        func century(_ n: Int) throws -> String? {
            let y = n <= 21 ? n * 100 - 50 : -(n * 100 - 50)
            return try value("Established", "\"inceptionYear\":\(y),\"inceptionPrecision\":\"century\"")
        }
        let expected = [1: "1st", 2: "2nd", 3: "3rd", 4: "4th", 10: "10th", 11: "11th", 12: "12th", 13: "13th", 14: "14th",
                        15: "15th", 19: "19th", 20: "20th", 21: "21st"]
        for (n, ordinal) in expected { #expect(try century(n) == "\(ordinal) century", "century \(n)") }
        for (n, ordinal) in [22: "22nd", 23: "23rd", 24: "24th", 111: "111th", 112: "112th"] { #expect(try century(n) == "\(ordinal) century BC", "century \(n) BC") }
    }

    @Test func aBCECenturyShowsBC() throws {
        func century(_ y: Int) throws -> String? { try value("Established", "\"inceptionYear\":\(y),\"inceptionPrecision\":\"century\"") }
        #expect(try century(-450) == "5th century BC")
        #expect(try century(-401) == "5th century BC")
        #expect(try century(-500) == "5th century BC")
        #expect(try century(-501) == "6th century BC")
        #expect(try century(-1) == "1st century BC")
        #expect(try century(-100) == "1st century BC")
        #expect(try century(-101) == "2nd century BC")
        #expect(try century(-1100) == "11th century BC")
    }

    @Test func aMillenniumPrecisionShowsTheOrdinalMillennium() throws {
        func millennium(_ y: Int) throws -> String? { try value("Established", "\"inceptionYear\":\(y),\"inceptionPrecision\":\"millennium\"") }
        #expect(try millennium(500) == "1st millennium")
        #expect(try millennium(1000) == "1st millennium")
        #expect(try millennium(1001) == "2nd millennium")
        #expect(try millennium(1500) == "2nd millennium")
        #expect(try millennium(-500) == "1st millennium BC")
        #expect(try millennium(-1000) == "1st millennium BC")
        #expect(try millennium(-1001) == "2nd millennium BC")
        #expect(try millennium(-3500) == "4th millennium BC")
    }

    @Test func anUnknownPrecisionIsDroppedAndTheYearIsExact() throws {
        for bad in ["\"decade\"", "\"Century\"", "\"\"", "\"  \"", "5", "true", "[\"century\"]"] {
            #expect(try value("Established", "\"inceptionYear\":1832,\"inceptionPrecision\":\(bad)") == "1832", "precision \(bad)")
        }
    }

    @Test func openedIsAPlainYear() throws {
        #expect(try value("Opened", "\"openedYear\":1889") == "1889")
        #expect(try value("Opened", "\"openedYear\":1889", locale: Locale(identifier: "de_DE")) == "1889")
        for bad in ["0", "-5", "\"1889\"", "1889.5", "null"] {
            #expect(try value("Opened", "\"openedYear\":\(bad),\"managedBy\":\"NPS\"") == nil, "openedYear \(bad)")
        }
    }

    // MARK: Text rows

    @Test func textRowsShowTheTrimmedText() throws {
        let fields = """
        "namedAfter":"  George Washington ","nickname":" Chocolate City\\n","motto":"\\tJustitia Omnibus","architect":" Gustave Eiffel ",
        "architecturalStyle":" Romanesque Revival ","highestPoint":" Mytikas "
        """
        let d = try details(fields)
        #expect(d.facts(unit: .metric) == [
            Fact(label: "Named after", value: "George Washington"), Fact(label: "Nickname", value: "Chocolate City"),
            Fact(label: "Motto", value: "Justitia Omnibus"), Fact(label: "Architect", value: "Gustave Eiffel"),
            Fact(label: "Style", value: "Romanesque Revival"), Fact(label: "Highest point", value: "Mytikas"),
        ])
        #expect(d.namedAfter == "George Washington")
    }

    @Test func blankOrWrongTypedTextsAreDropped() throws {
        let keys = ["namedAfter", "nickname", "motto", "architect", "architecturalStyle", "highestPoint"]
        for key in keys {
            for bad in ["\"\"", "\"   \"", "\"\\n\\t\"", "5", "true", "null", "[\"a\"]"] {
                let d = try details("\"\(key)\":\(bad),\"managedBy\":\"NPS\"")
                #expect(d.facts(unit: .metric) == [Fact(label: "Managed by", value: "NPS")], "\(key) \(bad)")
            }
        }
    }

    @Test func aNicknameOrMottoOver80CharactersIsDropped() throws {
        let eighty = String(repeating: "a", count: 80)
        let eightyOne = String(repeating: "a", count: 81)
        #expect(try value("Nickname", "\"nickname\":\"\(eighty)\"") == eighty)
        #expect(try value("Motto", "\"motto\":\"\(eighty)\"") == eighty)
        #expect(try value("Nickname", "\"nickname\":\"\(eightyOne)\"") == nil)
        #expect(try value("Motto", "\"motto\":\"\(eightyOne)\"") == nil)
        // The length is measured after trimming, in characters.
        #expect(try value("Nickname", "\"nickname\":\"  \(eighty)  \"") == eighty)
        let accents = String(repeating: "é", count: 80)
        #expect(try value("Motto", "\"motto\":\"\(accents)\"") == accents)
    }

    @Test func otherTextsHaveNoLengthLimit() throws {
        let long = String(repeating: "b", count: 200)
        #expect(try value("Named after", "\"namedAfter\":\"\(long)\"") == long)
        #expect(try value("Architect", "\"architect\":\"\(long)\"") == long)
    }

    // MARK: Sizes

    @Test func heightFollowsTheElevationNumberRules() throws {
        #expect(try value("Height", "\"heightMeters\":324") == "324 m")
        // 324 m = 1062.99 ft
        #expect(try value("Height", "\"heightMeters\":324", unit: .imperial) == "1,063 ft")
        #expect(try value("Height", "\"heightMeters\":1063.4") == "1,063 m")
        #expect(try value("Height", "\"heightMeters\":324", locale: Locale(identifier: "de_DE")) == "324 m")
        #expect(try value("Height", "\"heightMeters\":1324", locale: Locale(identifier: "de_DE")) == "1.324 m")
    }

    @Test func prominenceFollowsTheElevationNumberRules() throws {
        #expect(try value("Prominence", "\"prominenceMeters\":2355") == "2,355 m")
        // 2355 m = 7726.2 ft
        #expect(try value("Prominence", "\"prominenceMeters\":2355", unit: .imperial) == "7,726 ft")
    }

    @Test func floorsIsAPlainCount() throws {
        #expect(try value("Floors", "\"floors\":102") == "102")
        #expect(try value("Floors", "\"floors\":102", unit: .imperial) == "102")
    }

    @Test func aNonPositiveOrWrongTypedSizeDropsOnlyThatField() throws {
        for key in ["heightMeters", "lengthMeters", "prominenceMeters", "floors"] {
            for bad in ["0", "-3", "-0.5", "\"tall\"", "true", "null", "[1]"] {
                let d = try details("\"\(key)\":\(bad),\"managedBy\":\"NPS\"")
                #expect(d.facts(unit: .metric) == [Fact(label: "Managed by", value: "NPS")], "\(key) \(bad)")
            }
        }
        // A fractional floor count is not a count.
        #expect(try value("Floors", "\"floors\":1.5,\"managedBy\":\"NPS\"") == nil)
    }

    @Test func lengthInMetricUsesMetersUnderAKilometerThenKilometers() throws {
        #expect(try value("Length", "\"lengthMeters\":850") == "850 m")
        #expect(try value("Length", "\"lengthMeters\":999") == "999 m")
        #expect(try value("Length", "\"lengthMeters\":1000") == "1 km")
        #expect(try value("Length", "\"lengthMeters\":2737") == "2.7 km")
        #expect(try value("Length", "\"lengthMeters\":5000") == "5 km")
        #expect(try value("Length", "\"lengthMeters\":9900") == "9.9 km")
        #expect(try value("Length", "\"lengthMeters\":10000") == "10 km")
        #expect(try value("Length", "\"lengthMeters\":12345") == "12 km")
        #expect(try value("Length", "\"lengthMeters\":1234000") == "1,234 km")
        #expect(try value("Length", "\"lengthMeters\":2737", locale: Locale(identifier: "de_DE")) == "2,7 km")
    }

    @Test func lengthInImperialUsesFeetUnderAMileThenMiles() throws {
        // 850 m = 2788.7 ft; 1500 m = 4921.3 ft (under 5280 ft); 2000 m = 1.24 mi; 2737 m = 1.70 mi; 16 km = 9.94 mi; 100 km = 62.1 mi
        #expect(try value("Length", "\"lengthMeters\":850", unit: .imperial) == "2,789 ft")
        #expect(try value("Length", "\"lengthMeters\":1500", unit: .imperial) == "4,921 ft")
        #expect(try value("Length", "\"lengthMeters\":2000", unit: .imperial) == "1.2 mi")
        #expect(try value("Length", "\"lengthMeters\":2737", unit: .imperial) == "1.7 mi")
        #expect(try value("Length", "\"lengthMeters\":100000", unit: .imperial) == "62 mi")
        #expect(try value("Length", "\"lengthMeters\":1000000", unit: .imperial) == "621 mi")
    }

    // MARK: Area

    @Test func tinyAreasAreHidden() throws {
        #expect(try value("Area", "\"areaSquareKm\":0.0,\"managedBy\":\"NPS\"") == nil)
        #expect(try value("Area", "\"areaSquareKm\":0.01,\"managedBy\":\"NPS\"") == nil)
        #expect(try value("Area", "\"areaSquareKm\":0.049,\"managedBy\":\"NPS\"") == nil)
        #expect(try value("Area", "\"areaSquareKm\":0.04,\"managedBy\":\"NPS\"", unit: .imperial) == nil, "the threshold is on km², whatever the unit")
        #expect(try value("Area", "\"areaSquareKm\":0.06") == "0.1 km²")
        #expect(try value("Area", "\"areaSquareKm\":0.5") == "0.5 km²")
        #expect(try value("Area", "\"areaSquareKm\":2.5") == "2.5 km²")
    }

    // MARK: Decoding

    @Test func anOldRecordWithoutAnyNewKeyDecodesAndShowsOnlyTheOldRows() throws {
        let d = try decode("""
        {"summary":"Big valley.","inceptionYear":1890,"areaSquareKm":3000,"elevationMeters":1200,"managedBy":"NPS","annualVisitors":4000000,
         "unescoYear":1984,"sources":[]}
        """)
        #expect(d.population == nil && d.populationYear == nil && d.inceptionPrecision == nil && d.openedYear == nil)
        #expect(d.namedAfter == nil && d.architect == nil && d.architecturalStyle == nil && d.nickname == nil && d.motto == nil)
        #expect(d.heightMeters == nil && d.floors == nil && d.lengthMeters == nil && d.highestPoint == nil && d.prominenceMeters == nil)
        #expect(d.facts(unit: .metric).map(\.label) == ["Established", "Area", "Elevation", "Managed by", "Annual visitors", "UNESCO World Heritage"])
    }

    @Test func unknownExtraKeysAreIgnored() throws {
        let d = try decode("""
        {"population":10,"populationYear":2020,"nickname":"Big","futureField":{"a":[1,2]},"anotherNewKey":"x","sources":[]}
        """)
        #expect(d.population == 10 && d.nickname == "Big")
        let viaCatalog = try details("\"population\":10,\"populationYear\":2020,\"futureField\":{\"a\":1},\"nickname\":\"Big\"")
        #expect(viaCatalog.facts(unit: .metric) == [Fact(label: "Population", value: "10 (2020)"), Fact(label: "Nickname", value: "Big")])
    }

    @Test func aBadNewFieldNeverFailsTheWholeRecord() throws {
        let d = try decode("""
        {"summary":"Kept.","population":"x","populationYear":"y","inceptionPrecision":3,"openedYear":"z","namedAfter":1,"architect":[],
         "architecturalStyle":{},"heightMeters":"h","floors":"f","lengthMeters":false,"highestPoint":2,"prominenceMeters":"p",
         "nickname":9,"motto":null,"managedBy":"NPS","sources":[]}
        """)
        #expect(d.summary == "Kept.")
        #expect(d.facts(unit: .metric) == [Fact(label: "Managed by", value: "NPS")])
    }

    @Test func decodedValuesAreTheSanitisedOnes() throws {
        let d = try decode("""
        {"population":0,"populationYear":2020,"namedAfter":"  Someone ","nickname":"   ","heightMeters":-1,"floors":0,"sources":[]}
        """)
        #expect(d.population == nil)
        #expect(d.namedAfter == "Someone")
        #expect(d.nickname == nil)
        #expect(d.heightMeters == nil && d.floors == nil)
    }

    @Test func aFullRecordRoundTripsThroughEncodeAndDecode() throws {
        let original = try decode("""
        {"summary":"S","inceptionYear":-450,"inceptionPrecision":"century","openedYear":1889,"population":689545,"populationYear":2020,
         "namedAfter":"George Washington","architect":"Eiffel","architecturalStyle":"Gothic","heightMeters":324.5,"floors":102,"lengthMeters":2737.5,
         "highestPoint":"Mytikas","prominenceMeters":2355.25,"nickname":"Chocolate City","motto":"Justitia Omnibus","managedBy":"NPS","sources":[]}
        """)
        #expect(original.population == 689_545 && original.populationYear == 2020 && original.inceptionPrecision == "century")
        #expect(original.inceptionYear == -450 && original.openedYear == 1889 && original.floors == 102)
        #expect(original.heightMeters == 324.5 && original.lengthMeters == 2737.5 && original.prominenceMeters == 2355.25)
        let again = try JSONDecoder().decode(PlaceDetails.self, from: JSONEncoder().encode(original))
        #expect(again == original)
        #expect(again.facts(unit: .metric) == original.facts(unit: .metric))
    }

    @Test func anOldRecordEncodesWithoutAnyNewKey() throws {
        let old = try decode("{\"inceptionYear\":1890,\"managedBy\":\"NPS\",\"sources\":[]}")
        let json = try #require(String(data: JSONEncoder().encode(old), encoding: .utf8))
        for key in ["population", "populationYear", "inceptionPrecision", "openedYear", "namedAfter", "architect", "architecturalStyle", "heightMeters",
                    "floors", "lengthMeters", "highestPoint", "prominenceMeters", "nickname", "motto"] {
            #expect(!json.contains("\"\(key)\""), "\(key) leaked into the encoding of an old record")
        }
        #expect(try JSONDecoder().decode(PlaceDetails.self, from: Data(json.utf8)) == old)
    }

    // MARK: Content and validation

    @Test func everyNewRowCountsAsContent() throws {
        let snippets = [
            "\"population\":1000,\"populationYear\":2020", "\"openedYear\":1889", "\"namedAfter\":\"X\"", "\"architect\":\"X\"",
            "\"architecturalStyle\":\"X\"", "\"heightMeters\":5", "\"floors\":5", "\"lengthMeters\":5", "\"highestPoint\":\"X\"",
            "\"prominenceMeters\":5", "\"nickname\":\"X\"", "\"motto\":\"X\"",
        ]
        for s in snippets {
            let d = try decode("{\(s),\"sources\":[]}")
            #expect(d.hasContent, "\(s)")
            #expect(!d.facts(unit: .metric).isEmpty, "\(s)")
        }
        #expect(try !decode("{\"nickname\":\"  \",\"sources\":[]}").hasContent)
    }

    @Test func aRecordWithOnlyNewFieldsPassesTheCatalogValidation() throws {
        let c = try DetailsCatalog.decode(from: DetailsFixtures.data("\"nickname\":\"Big Apple\"", sources: "[]"))
        #expect(c.details(for: "wd:Q1")?.nickname == "Big Apple")
    }

    @Test func theCatalogAcceptsBCEAndEarlyInceptionYears() throws {
        func accepts(_ y: Int) -> Bool { (try? DetailsCatalog.decode(from: DetailsFixtures.data("\"inceptionYear\":\(y)"))) != nil }
        for y in [-4000, -2600, -753, -100, -1, 1, 450, 999, 1000, 2100] { #expect(accepts(y), "inceptionYear \(y)") }
        for y in [0, 2101, 3000] { #expect(!accepts(y), "inceptionYear \(y)") }
    }

    @Test func theUnescoYearKeepsItsRange() throws {
        func accepts(_ y: Int) -> Bool { (try? DetailsCatalog.decode(from: DetailsFixtures.data("\"unescoYear\":\(y)"))) != nil }
        #expect(accepts(1978) && accepts(1000) && accepts(2100))
        #expect(!accepts(999) && !accepts(-100) && !accepts(2101))
    }
}
