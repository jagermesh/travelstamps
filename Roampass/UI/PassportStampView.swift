import SwiftUI

/// Stable, process-independent hash for the visual treatment (String.hashValue changes at launch).
func stableHash(_ text: String, salt: UInt64 = 0) -> UInt64 {
    var h: UInt64 = 14695981039346656037 &+ salt &* 1099511628211
    for b in text.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
    return h
}

/// Six muted print-ink families, with lighter values on midnight paper.
enum PassportInk: Int, CaseIterable {
    case blue, graphite, pine, violet, wine, ochre

    static func forCountry(_ countryCode: String) -> Self {
        allCases[Int(stableHash(countryCode.uppercased(), salt: 7) % UInt64(allCases.count))]
    }

    func color(dark: Bool) -> Color {
        Theme.visaInk(self, dark: dark)
    }
}

/// Muted ink family used only for the central icon of a round visit stamp; the rings and
/// lettering keep the country ink so the impression stays one coherent stamp.
enum VisaStampAccent: CaseIterable {
    case moss, olive, slate, teal, indigo, plum, umber
}

extension VisaStampSymbol {
    /// The single place that maps a stamp symbol (every category and subtype the icon code
    /// handles, plus the named engravings) to its icon accent. Exhaustive: add new symbols here.
    var accent: VisaStampAccent {
        switch self {
        case .forest, .garden, .zoo: .moss
        case .desert, .plains, .canyon, .beach: .olive
        case .mountain, .glacier, .volcano, .cave, .ski: .slate
        case .coast, .lake, .river, .waterfall, .island, .wetland, .dive, .lighthouse: .teal
        case .city, .capital, .skyscraper, .tower, .bridge, .airport, .gate, .themePark,
             .liberty, .eiffel, .bigBen, .sydneyOpera, .burjKhalifa, .kyiv, .kharkiv: .indigo
        case .temple, .cathedral, .mosque, .sacred,
             .tajMahal, .sagradaFamilia, .notreDame, .christRedeemer, .angkorWat: .plum
        case .historic, .monument, .castle, .ruins, .landmark,
             .giza, .pisa, .greatWall, .stonehenge, .petra, .sphinx: .umber
        }
    }
}

/// Original line drawings. The string mapper also accepts landscape categories that
/// the current catalog represents with a broader Biome and a more specific subtype.
enum VisaStampSymbol: String, CaseIterable {
    case mountain, coast, forest, desert, lake, river, waterfall, canyon, cave
    case plains, wetland, island, city, historic, monument, glacier, volcano
    case bridge, castle, lighthouse, tower, skyscraper, capital, ruins, temple
    case cathedral, mosque, sacred, gate, airport, beach, ski, dive, zoo, garden, themePark, landmark
    case liberty, eiffel, bigBen, tajMahal, giza, sydneyOpera, sagradaFamilia, pisa, notreDame, christRedeemer
    case greatWall, stonehenge, petra, angkorWat, sphinx, burjKhalifa
    case kyiv, kharkiv

    static func forBiome(_ biome: String) -> Self {
        Self(rawValue: biome.lowercased()) ?? .plains
    }

    static func forBiome(_ biome: Biome, subtype: String = "") -> Self {
        switch subtype {
        case "river": return .river
        case "waterfall": return .waterfall
        case "island": return .island
        case "mountain": return .mountain
        case "cave": return .cave
        case "bridge": return .bridge
        case "castle": return .castle
        case "lighthouse": return .lighthouse
        case "monument": return .monument
        case "tower": return .tower
        case "skyscraper": return .skyscraper
        case "city": return .city
        case "capital": return .capital
        case "archaeological_site": return .ruins
        case "temple": return .temple
        case "cathedral", "basilica": return .cathedral
        case "mosque": return .mosque
        case "sacred_site": return .sacred
        case "gate": return .gate
        case "airport": return .airport
        case "beach": return .beach
        case "ski_resort": return .ski
        case "dive_site": return .dive
        case "zoo": return .zoo
        case "garden": return .garden
        case "theme_park": return .themePark
        case "landmark", "tourist_attraction": return .landmark
        // Protected areas and mixed heritage sites retain their landscape engraving.
        default: return forBiome(biome.rawValue)
        }
    }

    static func forPlace(_ place: Place) -> Self {
        // A small collection of named engravings, independent of catalog subtype.
        switch place.id {
        case "wd:Q9202", "wd:Q359939": return .liberty
        case "wd:Q243": return .eiffel
        case "wd:Q41225": return .bigBen
        case "wd:Q9141": return .tajMahal
        case "wd:Q12508", "wd:Q37200", "wd:Q208358", "wd:Q238623": return .giza
        case "wd:Q45178": return .sydneyOpera
        case "wd:Q48435": return .sagradaFamilia
        case "wd:Q39054": return .pisa
        case "wd:Q2981": return .notreDame
        case "wd:Q79961": return .christRedeemer
        case "wd:Q65961372": return .greatWall
        case "wd:Q587584": return .stonehenge
        case "wd:Q5788": return .petra
        case "wd:Q43473": return .angkorWat
        case "wd:Q130958": return .sphinx
        case "wd:Q12495": return .burjKhalifa
        case "wd:Q1899": return .kyiv
        case "wd:Q42308": return .kharkiv
        default: return forBiome(place.biome, subtype: place.subtype)
        }
    }

    /// All coordinates are in a 60 × 44 engraving space, independent of stamp size.
    fileprivate var engraving: Path {
        var p = Path()
        func line(_ points: (CGFloat, CGFloat)...) {
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            p.addEllipse(in: CGRect(x: x, y: y, width: w, height: h))
        }
        func wave(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            p.move(to: CGPoint(x: x, y: y))
            p.addQuadCurve(to: CGPoint(x: x + w / 2, y: y), control: CGPoint(x: x + w / 4, y: y - h))
            p.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w * 3 / 4, y: y + h))
        }
        func pine(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
            line((x, y), (x, y + 30 * s))
            line((x - 7 * s, y + 12 * s), (x, y), (x + 7 * s, y + 12 * s))
            line((x - 10 * s, y + 20 * s), (x, y + 8 * s), (x + 10 * s, y + 20 * s))
            line((x - 12 * s, y + 26 * s), (x, y + 15 * s), (x + 12 * s, y + 26 * s))
        }
        switch self {
        case .mountain, .glacier:
            line((2, 36), (18, 13), (25, 24), (37, 5), (58, 36), (2, 36))
            line((30, 16), (35, 20), (39, 15), (44, 19))
            if self == .glacier {
                line((13, 36), (21, 27), (27, 31), (34, 24), (43, 36))
                line((22, 32), (24, 36))
                line((35, 31), (39, 36))
            }
        case .coast:
            p.move(to: CGPoint(x: 3, y: 31))
            p.addQuadCurve(to: CGPoint(x: 27, y: 12), control: CGPoint(x: 14, y: 31))
            p.addQuadCurve(to: CGPoint(x: 49, y: 18), control: CGPoint(x: 44, y: 0))
            p.addQuadCurve(to: CGPoint(x: 36, y: 29), control: CGPoint(x: 37, y: 14))
            p.addQuadCurve(to: CGPoint(x: 57, y: 31), control: CGPoint(x: 42, y: 37))
            wave(3, 38, 27, 5); wave(30, 38, 27, 5)
        case .forest:
            pine(30, 3, 1.15); pine(11, 15, 0.75); pine(49, 13, 0.8)
            line((2, 39), (58, 39))
        case .desert:
            ellipse(38, 3, 11, 11)
            p.move(to: CGPoint(x: 2, y: 34))
            p.addQuadCurve(to: CGPoint(x: 35, y: 34), control: CGPoint(x: 16, y: 12))
            p.addQuadCurve(to: CGPoint(x: 58, y: 31), control: CGPoint(x: 46, y: 41))
            p.move(to: CGPoint(x: 2, y: 40))
            p.addQuadCurve(to: CGPoint(x: 30, y: 39), control: CGPoint(x: 15, y: 30))
            p.addQuadCurve(to: CGPoint(x: 58, y: 37), control: CGPoint(x: 43, y: 45))
        case .lake:
            line((3, 24), (20, 7), (33, 22), (44, 12), (57, 24))
            wave(3, 30, 27, 3); wave(30, 30, 27, 3)
            wave(11, 37, 38, 3)
        case .river:
            line((3, 19), (18, 4), (31, 18), (44, 7), (57, 21))
            p.move(to: CGPoint(x: 31, y: 18))
            p.addQuadCurve(to: CGPoint(x: 40, y: 30), control: CGPoint(x: 58, y: 26))
            p.addQuadCurve(to: CGPoint(x: 16, y: 41), control: CGPoint(x: 12, y: 36))
            p.move(to: CGPoint(x: 26, y: 21))
            p.addQuadCurve(to: CGPoint(x: 28, y: 29), control: CGPoint(x: 39, y: 26))
            p.addQuadCurve(to: CGPoint(x: 6, y: 41), control: CGPoint(x: 0, y: 33))
        case .waterfall:
            line((2, 40), (8, 12), (18, 12), (18, 6), (40, 6), (40, 12), (52, 12), (58, 40))
            for x: CGFloat in [22, 30, 38] {
                p.move(to: CGPoint(x: x, y: 10))
                p.addQuadCurve(to: CGPoint(x: x - 3, y: 34), control: CGPoint(x: x + 2, y: 30))
            }
            wave(15, 39, 30, 4)
        case .canyon:
            line((2, 6), (13, 6), (16, 13), (22, 13), (24, 25), (30, 29),
                 (35, 24), (38, 15), (44, 15), (48, 7), (58, 7))
            line((2, 16), (13, 18), (16, 29), (24, 35))
            line((58, 17), (47, 20), (44, 31), (36, 35))
            wave(19, 40, 24, 4)
        case .cave:
            line((3, 39), (8, 20), (16, 7), (29, 3), (43, 8), (53, 18), (58, 39))
            line((13, 39), (16, 24), (24, 15), (34, 13), (44, 24), (48, 39))
            line((24, 15), (29, 25), (33, 14)); line((38, 18), (40, 29), (44, 24))
            line((13, 39), (48, 39))
        case .plains:
            p.move(to: CGPoint(x: 2, y: 30))
            p.addQuadCurve(to: CGPoint(x: 58, y: 30), control: CGPoint(x: 31, y: 11))
            for x: CGFloat in [9, 23, 44, 53] {
                line((x, 39), (x, 27)); line((x - 4, 29), (x, 34), (x + 4, 26))
            }
            for i in 0..<5 {
                let a = Double(i) * 2 * .pi / 5
                ellipse(33 + 4 * cos(a) - 2.3, 14 + 4 * sin(a) - 2.3, 4.6, 4.6)
            }
            line((33, 19), (33, 26))
        case .wetland:
            for x: CGFloat in [12, 25, 43, 50] {
                line((x, 32), (x, 9)); line((x - 7, 17), (x, 28), (x + 6, 19))
            }
            ellipse(9, 4, 6, 10); ellipse(40, 4, 6, 10)
            wave(3, 37, 27, 4); wave(30, 37, 27, 4)
        case .island:
            p.move(to: CGPoint(x: 5, y: 31))
            p.addQuadCurve(to: CGPoint(x: 55, y: 31), control: CGPoint(x: 30, y: 11))
            line((5, 31), (55, 31)); wave(8, 38, 44, 4)
            p.move(to: CGPoint(x: 30, y: 22))
            p.addQuadCurve(to: CGPoint(x: 36, y: 7), control: CGPoint(x: 27, y: 12))
            for x: CGFloat in [19, 28, 45, 53] {
                p.move(to: CGPoint(x: 36, y: 7))
                p.addQuadCurve(to: CGPoint(x: x, y: 12), control: CGPoint(x: (x + 36) / 2, y: -1))
            }
        case .city:
            line((3, 39), (57, 39))
            line((6, 39), (6, 19), (20, 19), (20, 39))
            line((24, 39), (24, 4), (39, 4), (39, 39))
            line((43, 39), (43, 14), (54, 14), (54, 39))
            for y: CGFloat in [10, 16, 22, 28, 34] { line((29, y), (34, y)) }
            for y: CGFloat in [25, 31] { line((10, y), (16, y)); line((46, y), (51, y)) }
        case .historic:
            line((5, 15), (30, 4), (55, 15), (5, 15))
            line((7, 19), (53, 19)); line((7, 34), (53, 34)); line((3, 39), (57, 39))
            for x: CGFloat in [13, 25, 37, 47] { line((x, 20), (x, 33)) }
        case .monument:
            line((5, 39), (55, 39)); line((12, 34), (48, 34), (48, 39), (12, 39), (12, 34))
            line((22, 34), (25, 8), (30, 3), (35, 8), (38, 34))
            line((27, 12), (27, 28))
        case .bridge:
            // Suspension bridge: twin towers, cables and a straight deck.
            line((3, 30), (57, 30)); line((3, 34), (57, 34))
            for x: CGFloat in [14, 46] {
                line((x - 2, 39), (x - 2, 8), (x + 2, 8), (x + 2, 39))
            }
            line((3, 23), (14, 8)); line((46, 8), (57, 23))
            p.move(to: CGPoint(x: 16, y: 9))
            p.addQuadCurve(to: CGPoint(x: 44, y: 9), control: CGPoint(x: 30, y: 42))
            line((22, 19), (22, 30)); line((30, 25), (30, 30)); line((38, 19), (38, 30))
        case .castle:
            line((5, 39), (5, 10), (9, 10), (9, 16), (14, 16), (14, 10), (19, 10),
                 (19, 24), (25, 24), (25, 19), (35, 19), (35, 24), (41, 24),
                 (41, 10), (46, 10), (46, 16), (51, 16), (51, 10), (55, 10), (55, 39), (5, 39))
            line((25, 39), (25, 32), (30, 27), (35, 32), (35, 39))
        case .lighthouse:
            line((18, 35), (21, 14), (39, 14), (42, 35), (18, 35))
            line((21, 14), (21, 5), (39, 5), (39, 14))
            line((18, 5), (30, 0), (42, 5)); line((30, 5), (30, 14))
            line((4, 5), (14, 10)); line((56, 5), (46, 10))
            line((5, 16), (14, 13)); line((55, 16), (46, 13))
            wave(3, 40, 27, 3); wave(30, 40, 27, 3)
        case .tower:
            line((14, 39), (46, 39)); line((23, 39), (28, 20), (32, 20), (37, 39))
            line((18, 20), (18, 14), (42, 14), (42, 20), (18, 20))
            line((18, 14), (30, 8), (42, 14)); line((30, 8), (30, 2))
        case .skyscraper:
            line((7, 39), (53, 39)); line((17, 39), (17, 13), (24, 13), (24, 6),
                 (36, 6), (36, 13), (43, 13), (43, 39))
            line((30, 6), (30, 1)); line((26, 16), (26, 34)); line((34, 16), (34, 34))
        case .capital:
            // A civic dome, not a particular government building.
            line((7, 39), (53, 39)); line((10, 34), (50, 34)); line((10, 21), (50, 21))
            p.move(to: CGPoint(x: 18, y: 17))
            p.addQuadCurve(to: CGPoint(x: 30, y: 4), control: CGPoint(x: 18, y: 9))
            p.addQuadCurve(to: CGPoint(x: 42, y: 17), control: CGPoint(x: 42, y: 9))
            line((15, 17), (45, 17))
            for x: CGFloat in [15, 25, 35, 45] { line((x, 23), (x, 33)) }
        case .ruins:
            line((5, 39), (55, 39)); line((8, 34), (52, 34))
            line((11, 34), (11, 12), (19, 12), (19, 34))
            line((25, 34), (25, 19), (29, 15), (34, 19), (34, 34))
            line((41, 34), (41, 6), (49, 6), (49, 34))
            line((8, 12), (22, 12)); line((38, 6), (52, 6))
        case .temple:
            // A generic tiered temple, with no religious emblem.
            line((9, 39), (51, 39)); line((15, 34), (45, 34)); line((17, 23), (17, 34)); line((43, 23), (43, 34))
            line((7, 23), (30, 11), (53, 23), (7, 23))
            line((16, 12), (30, 3), (44, 12)); line((25, 25), (25, 33)); line((35, 25), (35, 33))
        case .cathedral:
            line((7, 39), (53, 39)); line((10, 39), (10, 16), (18, 5), (26, 16), (26, 39))
            line((34, 39), (34, 16), (42, 5), (50, 16), (50, 39))
            line((26, 23), (30, 17), (34, 23)); ellipse(27, 25, 6, 6)
            line((26, 39), (26, 34), (30, 30), (34, 34), (34, 39))
        case .mosque:
            line((7, 39), (53, 39)); line((13, 39), (13, 24), (47, 24), (47, 39))
            p.move(to: CGPoint(x: 16, y: 24))
            p.addQuadCurve(to: CGPoint(x: 30, y: 7), control: CGPoint(x: 12, y: 17))
            p.addQuadCurve(to: CGPoint(x: 44, y: 24), control: CGPoint(x: 48, y: 17))
            line((6, 39), (6, 9), (10, 4), (14, 9), (14, 21))
            line((46, 21), (46, 9), (50, 4), (54, 9), (54, 39))
            line((26, 39), (26, 32), (30, 28), (34, 32), (34, 39))
        case .sacred:
            // A quiet light above an open stepped platform, independent of faith.
            ellipse(24, 5, 12, 12)
            line((30, 1), (30, 3)); line((17, 11), (21, 11)); line((39, 11), (43, 11))
            line((18, 3), (21, 6)); line((42, 3), (39, 6))
            line((22, 26), (38, 26)); line((16, 32), (44, 32)); line((9, 39), (51, 39))
            line((22, 26), (16, 32), (9, 39)); line((38, 26), (44, 32), (51, 39))
        case .gate:
            line((7, 39), (7, 9), (53, 9), (53, 39)); line((4, 9), (56, 9)); line((4, 39), (56, 39))
            p.move(to: CGPoint(x: 20, y: 39))
            p.addLine(to: CGPoint(x: 20, y: 26))
            p.addQuadCurve(to: CGPoint(x: 40, y: 26), control: CGPoint(x: 30, y: 4))
            p.addLine(to: CGPoint(x: 40, y: 39))
            line((13, 15), (13, 33)); line((47, 15), (47, 33))
        case .airport:
            // Top view of an anonymous airliner, without markings.
            line((30, 2), (33, 7), (33, 16), (54, 28), (54, 32), (33, 25), (33, 35),
                 (40, 40), (40, 43), (30, 40), (20, 43), (20, 40), (27, 35), (27, 25),
                 (6, 32), (6, 28), (27, 16), (27, 7), (30, 2))
        case .beach:
            p.move(to: CGPoint(x: 8, y: 24))
            p.addQuadCurve(to: CGPoint(x: 48, y: 24), control: CGPoint(x: 28, y: -1))
            line((8, 24), (48, 24)); line((28, 24), (28, 36)); line((20, 36), (37, 36))
            ellipse(46, 3, 9, 9); wave(2, 41, 26, 2); wave(30, 41, 26, 2)
        case .ski:
            line((8, 8), (10, 4), (14, 4), (48, 39), (44, 42), (8, 8))
            line((49, 8), (47, 4), (43, 4), (9, 39), (13, 42), (27, 27))
            line((34, 18), (43, 9))
        case .dive:
            line((7, 14), (25, 14), (30, 18), (35, 14), (51, 14), (51, 26),
                 (46, 33), (36, 33), (30, 27), (24, 33), (13, 33), (7, 26), (7, 14))
            line((51, 23), (56, 23), (56, 5), (51, 5))
            ellipse(12, 3, 4, 4); ellipse(19, 5, 6, 6)
        case .zoo:
            // A paw print represents animal encounters, not one particular species.
            ellipse(8, 14, 9, 12); ellipse(20, 4, 9, 13); ellipse(32, 4, 9, 13); ellipse(44, 14, 9, 12)
            p.move(to: CGPoint(x: 30, y: 21))
            p.addQuadCurve(to: CGPoint(x: 47, y: 36), control: CGPoint(x: 40, y: 21))
            p.addQuadCurve(to: CGPoint(x: 30, y: 39), control: CGPoint(x: 50, y: 43))
            p.addQuadCurve(to: CGPoint(x: 13, y: 36), control: CGPoint(x: 10, y: 43))
            p.addQuadCurve(to: CGPoint(x: 30, y: 21), control: CGPoint(x: 20, y: 21))
        case .garden:
            ellipse(27, 12, 6, 6)
            ellipse(23, 2, 14, 12); ellipse(34, 10, 12, 12); ellipse(23, 19, 14, 12); ellipse(14, 10, 12, 12)
            line((30, 31), (30, 41))
            p.move(to: CGPoint(x: 30, y: 39)); p.addQuadCurve(to: CGPoint(x: 46, y: 31), control: CGPoint(x: 43, y: 39))
            p.move(to: CGPoint(x: 30, y: 39)); p.addQuadCurve(to: CGPoint(x: 14, y: 31), control: CGPoint(x: 17, y: 39))
        case .themePark:
            ellipse(13, 2, 34, 34); ellipse(27, 16, 6, 6)
            line((30, 2), (30, 16)); line((30, 22), (30, 36))
            line((13, 19), (27, 19)); line((33, 19), (47, 19))
            line((18, 7), (28, 17)); line((32, 21), (42, 31))
            line((42, 7), (32, 17)); line((28, 21), (18, 31))
            line((27, 22), (18, 41), (42, 41), (33, 22))
        case .landmark:
            // An original map marker for an otherwise unspecified attraction.
            p.move(to: CGPoint(x: 30, y: 40))
            p.addQuadCurve(to: CGPoint(x: 15, y: 17), control: CGPoint(x: 15, y: 25))
            p.addQuadCurve(to: CGPoint(x: 30, y: 3), control: CGPoint(x: 15, y: 3))
            p.addQuadCurve(to: CGPoint(x: 45, y: 17), control: CGPoint(x: 45, y: 3))
            p.addQuadCurve(to: CGPoint(x: 30, y: 40), control: CGPoint(x: 45, y: 25))
            ellipse(25, 12, 10, 10)
        case .liberty:
            // Crown, raised torch, tablet and flowing robe, on a small plinth.
            line((17, 41), (45, 41), (45, 37), (17, 37), (17, 41))
            line((23, 37), (26, 25), (25, 19), (18, 12), (15, 8), (18, 6), (27, 16), (31, 18))
            line((37, 18), (41, 21), (43, 36), (36, 37)); line((28, 37), (32, 26))
            ellipse(30, 10, 8, 8)
            line((29, 12), (26, 7)); line((31, 10), (30, 5)); line((34, 10), (34, 4))
            line((37, 10), (40, 5)); line((39, 12), (44, 8))
            line((15, 8), (12, 5), (19, 5), (18, 6))
            line((13, 5), (12, 2), (16, 0), (19, 3), (18, 5))
            line((41, 21), (34, 22), (34, 29), (41, 28))
        case .eiffel:
            // Splayed lattice legs, platforms and the open central arch.
            line((8, 40), (20, 26), (25, 15), (28, 5), (28, 2),
                 (32, 2), (32, 5), (35, 15), (40, 26), (52, 40))
            line((30, 0), (30, 2)); line((24, 15), (36, 15)); line((18, 26), (42, 26))
            line((20, 26), (30, 15), (40, 26)); line((27, 5), (33, 5))
            p.move(to: CGPoint(x: 18, y: 40))
            p.addQuadCurve(to: CGPoint(x: 42, y: 40), control: CGPoint(x: 30, y: 23))
            line((5, 40), (18, 40)); line((42, 40), (55, 40))
        case .bigBen:
            // Square clock tower with a tiered pointed roof.
            line((15, 40), (45, 40)); line((21, 40), (21, 14), (39, 14), (39, 40))
            line((18, 14), (22, 9), (27, 9), (30, 1), (33, 9), (38, 9), (42, 14))
            line((18, 27), (42, 27)); ellipse(24, 16, 12, 10)
            line((30, 18), (30, 21), (33, 22))
            line((25, 30), (25, 37)); line((30, 30), (30, 37)); line((35, 30), (35, 37))
            line((18, 39), (42, 39))
        case .tajMahal:
            // Central onion dome, arched entrance and four distant minarets.
            line((2, 40), (58, 40)); line((13, 36), (47, 36), (47, 40), (13, 40), (13, 36))
            line((16, 36), (16, 22), (44, 22), (44, 36))
            p.move(to: CGPoint(x: 20, y: 22))
            p.addQuadCurve(to: CGPoint(x: 30, y: 6), control: CGPoint(x: 14, y: 14))
            p.addQuadCurve(to: CGPoint(x: 40, y: 22), control: CGPoint(x: 46, y: 14))
            line((30, 6), (30, 2)); line((26, 36), (26, 30), (30, 26), (34, 30), (34, 36))
            for x: CGFloat in [5, 11, 49, 55] {
                line((x - 1.5, 40), (x - 1.5, 18), (x, 15), (x + 1.5, 18), (x + 1.5, 40))
            }
        case .giza:
            // Three pyramid peaks and their receding faces.
            line((2, 37), (13, 19), (23, 37), (2, 37)); line((13, 19), (17, 37))
            line((18, 29), (30, 3), (47, 37), (23, 37)); line((30, 3), (37, 37))
            line((43, 29), (49, 16), (59, 37), (47, 37)); line((49, 16), (53, 37))
            line((2, 40), (58, 40))
        case .sydneyOpera:
            // Overlapping shell sails rising from the waterfront podium.
            line((3, 38), (57, 38)); line((7, 34), (53, 34), (57, 38), (3, 38), (7, 34))
            p.move(to: CGPoint(x: 8, y: 34))
            p.addQuadCurve(to: CGPoint(x: 18, y: 9), control: CGPoint(x: 6, y: 19))
            p.addQuadCurve(to: CGPoint(x: 30, y: 34), control: CGPoint(x: 28, y: 18))
            p.move(to: CGPoint(x: 23, y: 24))
            p.addQuadCurve(to: CGPoint(x: 33, y: 3), control: CGPoint(x: 26, y: 13))
            p.addQuadCurve(to: CGPoint(x: 43, y: 34), control: CGPoint(x: 43, y: 16))
            p.move(to: CGPoint(x: 40, y: 20))
            p.addQuadCurve(to: CGPoint(x: 49, y: 12), control: CGPoint(x: 45, y: 15))
            p.addQuadCurve(to: CGPoint(x: 54, y: 34), control: CGPoint(x: 56, y: 21))
            wave(11, 41, 38, 1.5)
        case .sagradaFamilia:
            // Four narrow, tapering basilica spires and central arched facade.
            line((5, 40), (55, 40)); line((10, 40), (10, 28), (50, 28), (50, 40))
            for (x, y): (CGFloat, CGFloat) in [(13, 9), (24, 3), (36, 3), (47, 9)] {
                line((x - 4, 28), (x - 3, y + 8), (x, y), (x + 3, y + 8), (x + 4, 28))
                line((x, y + 10), (x, 22))
            }
            line((24, 40), (24, 34), (30, 29), (36, 34), (36, 40))
        case .pisa:
            // Slightly leaning cylindrical tower with horizontal arcades.
            line((9, 40), (51, 40))
            line((19, 40), (28, 4), (43, 8), (35, 40))
            line((28, 4), (30, 1), (43, 4), (43, 8))
            for y: CGFloat in [13, 20, 27, 34] {
                let x = 28 - (y - 4) / 4
                line((x, y), (x + 15, y + 4))
                if y < 34 { line((x + 7, y + 2), (x + 5, y + 7)) }
            }
        case .notreDame:
            // Broad Gothic facade, square bell towers and round rose window.
            line((6, 40), (54, 40))
            line((10, 40), (10, 4), (23, 4), (23, 16), (37, 16), (37, 4), (50, 4), (50, 40))
            line((12, 11), (21, 11)); line((39, 11), (48, 11))
            line((15, 14), (15, 22)); line((18, 14), (18, 22))
            line((42, 14), (42, 22)); line((45, 14), (45, 22))
            line((10, 27), (50, 27)); ellipse(26, 18, 8, 8)
            line((25, 40), (25, 34), (30, 29), (35, 34), (35, 40))
            line((13, 40), (13, 35), (17, 32), (21, 35), (21, 40))
            line((39, 40), (39, 35), (43, 32), (47, 35), (47, 40))
        case .christRedeemer:
            // Outstretched arms and a long robe above the small hilltop pedestal.
            ellipse(26, 1, 8, 8)
            line((26, 9), (22, 12), (4, 13), (4, 18), (22, 18), (20, 35),
                 (40, 35), (38, 18), (56, 18), (56, 13), (38, 12), (34, 9))
            line((27, 19), (24, 35)); line((33, 19), (36, 35))
            line((22, 35), (22, 39), (38, 39), (38, 35)); line((16, 42), (44, 42))
        case .greatWall:
            // Battlemented wall snaking uphill between two watchtowers.
            line((3, 36), (10, 28), (17, 28), (24, 20), (31, 20), (38, 11), (47, 11))
            line((3, 41), (12, 34), (19, 34), (26, 26), (34, 26), (40, 17), (55, 17))
            line((7, 31), (7, 21), (11, 21), (11, 24), (15, 24), (15, 21), (19, 21), (19, 30))
            line((44, 12), (44, 3), (48, 3), (48, 6), (52, 6), (52, 3), (56, 3), (56, 17))
            line((22, 23), (22, 19), (26, 19), (26, 16), (30, 16), (30, 20))
            line((34, 22), (34, 15), (38, 15), (38, 12))
        case .stonehenge:
            // Three lintelled trilithons with staggered stone uprights.
            line((3, 40), (57, 40))
            line((5, 39), (6, 15), (14, 14), (15, 39))
            line((20, 39), (19, 15), (26, 14), (27, 39))
            line((3, 10), (28, 9), (28, 14), (4, 15), (3, 10))
            line((32, 39), (33, 8), (40, 7), (41, 39))
            line((47, 39), (46, 8), (54, 9), (55, 39))
            line((30, 3), (56, 4), (56, 9), (31, 8), (30, 3))
        case .petra:
            // Rock-cut Treasury facade framed by canyon edges.
            line((2, 41), (5, 23), (3, 6)); line((58, 41), (55, 23), (57, 6))
            line((9, 41), (51, 41)); line((12, 38), (12, 25), (48, 25), (48, 38))
            line((10, 25), (26, 16), (26, 25)); line((34, 25), (34, 16), (50, 25))
            line((21, 16), (30, 9), (39, 16), (21, 16))
            line((27, 9), (27, 5), (33, 5), (33, 9))
            for x: CGFloat in [17, 23, 37, 43] { line((x, 27), (x, 38)) }
            line((26, 41), (26, 32), (34, 32), (34, 41))
        case .angkorWat:
            // Three tiered lotus-bud towers rising above the galleries.
            line((3, 41), (57, 41)); line((6, 36), (54, 36)); line((9, 31), (51, 31))
            for (x, y): (CGFloat, CGFloat) in [(14, 12), (30, 2), (46, 12)] {
                line((x - 8, 31), (x - 8, y + 17), (x - 5, y + 17), (x - 5, y + 11),
                     (x - 3, y + 11), (x - 3, y + 5), (x, y),
                     (x + 3, y + 5), (x + 3, y + 11), (x + 5, y + 11),
                     (x + 5, y + 17), (x + 8, y + 17), (x + 8, 31))
            }
            line((26, 41), (26, 31)); line((34, 31), (34, 41))
        case .sphinx:
            // Human profile, striped headdress silhouette and recumbent lion body.
            line((2, 40), (58, 40))
            line((5, 37), (5, 34), (18, 34), (18, 23), (15, 18), (10, 16),
                 (12, 12), (10, 8), (14, 3), (24, 3), (28, 10), (28, 21))
            line((14, 3), (16, 10), (16, 18)); line((24, 5), (23, 19))
            line((28, 21), (37, 22), (48, 22), (55, 28), (56, 37), (5, 37))
            line((20, 34), (26, 37)); line((46, 27), (48, 34), (39, 37))
        case .burjKhalifa:
            // Familiar tapered tower with multiple stepped, asymmetric setbacks.
            line((9, 41), (51, 41))
            line((16, 41), (16, 30), (20, 30), (20, 23), (24, 23), (24, 16),
                 (28, 16), (28, 8), (32, 8), (32, 14), (35, 14), (35, 22),
                 (39, 22), (39, 29), (44, 29), (44, 41))
            line((30, 0), (30, 8)); line((23, 30), (23, 38)); line((30, 19), (30, 38))
            line((37, 31), (37, 38))
        case .kyiv:
            // Terraced Dnipro hills with the skyline's distinctive domes.
            line((3, 35), (13, 30), (27, 30), (35, 35), (57, 35))
            line((11, 30), (11, 18), (21, 18), (21, 30))
            p.move(to: CGPoint(x: 11, y: 18))
            p.addQuadCurve(to: CGPoint(x: 16, y: 9), control: CGPoint(x: 8, y: 14))
            p.addQuadCurve(to: CGPoint(x: 21, y: 18), control: CGPoint(x: 24, y: 14))
            line((25, 30), (25, 15), (35, 15), (35, 30))
            p.move(to: CGPoint(x: 24, y: 15))
            p.addQuadCurve(to: CGPoint(x: 30, y: 4), control: CGPoint(x: 21, y: 10))
            p.addQuadCurve(to: CGPoint(x: 36, y: 15), control: CGPoint(x: 39, y: 10))
            line((42, 35), (42, 24), (48, 24), (48, 35))
            line((42, 24), (45, 17), (48, 24))
            wave(3, 40, 27, 2); wave(30, 40, 27, 2)
        case .kharkiv:
            // Derzhprom's monumental stepped, interconnected constructivist blocks.
            line((4, 40), (56, 40))
            line((5, 40), (5, 22), (9, 22), (9, 16), (18, 16), (18, 40))
            line((23, 40), (23, 11), (27, 11), (27, 5), (34, 5), (34, 11), (38, 11), (38, 40))
            line((43, 40), (43, 16), (51, 16), (51, 22), (55, 22), (55, 40))
            line((18, 22), (23, 22)); line((18, 26), (23, 26))
            line((38, 22), (43, 22)); line((38, 26), (43, 26))
            for y: CGFloat in [17, 24, 31] { line((29, y), (32, y)) }
            for y: CGFloat in [27, 33] { line((10, y), (14, y)); line((47, y), (51, y)) }
        case .volcano:
            line((3, 37), (21, 13), (39, 13), (57, 37), (3, 37))
            line((21, 13), (28, 20), (36, 17), (39, 13))
            wave(20, 7, 20, 5)
        }
        return p
    }
}

/// Independent, transparent, round visit stamp. The artwork has fixed typography;
/// only the whole drawing scales. Nominal diameters are 160 pt and 200 pt.
struct VisaStamp: View {
    let placeName: String
    let region: String?
    let country: String
    let date: Date?
    let symbol: VisaStampSymbol
    let ink: PassportInk
    let rotation: Angle
    var size: CGFloat = 160
    var showsSymbolWithDate = true
    var inkTexture = true

    @Environment(\.colorScheme) private var colorScheme

    private let center = CGPoint(x: 80, y: 80)
    private let radius: CGFloat = 63.5
    private let topSpan = 220.0 * Double.pi / 180
    private let bottomSpan = 126.0 * Double.pi / 180

    static let standardSize: CGFloat = 160
    static let largeSize: CGFloat = 200

    static func rotation(for placeID: String, seed: Int) -> Angle {
        let value = stableHash(placeID, salt: UInt64(truncatingIfNeeded: seed))
        // Most impressions are nearly straight; some lean by 8–20 degrees.
        let magnitude = value % 4 == 0 ? 8 + Double((value >> 6) % 13) : Double((value >> 6) % 8)
        return .degrees(value & 1 == 0 ? magnitude : -magnitude)
    }

    private var location: String {
        if let region, !region.isEmpty, region != country { return "\(region), \(country)" }
        return country
    }

    private var dateText: String? {
        guard let date else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM dd yyyy"
        return formatter.string(from: date).uppercased()
    }

    var body: some View {
        Canvas { context, renderedSize in
            var canvas = context
            let scale = min(renderedSize.width, renderedSize.height) / Self.standardSize
            canvas.scaleBy(x: scale, y: scale)
            // Rotate in the circle itself: unlike a rectangular frame the circle does not
            // grow when turned. A small margin prevents edge clipping with the ink texture.
            canvas.translateBy(x: center.x, y: center.y)
            canvas.rotate(by: rotation)
            canvas.translateBy(x: -center.x, y: -center.y)
            let color = ink.color(dark: colorScheme == .dark)
            let accent = Theme.visaAccent(symbol.accent, dark: colorScheme == .dark)
            canvas.drawLayer { layer in
                drawInk(layer, color: color, accent: accent)
                if inkTexture { wear(&layer) }
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(placeName), \(location), visited, \(dateText ?? "date unknown")")
    }

    private func drawInk(_ ctx: GraphicsContext, color: Color, accent: Color) {
        for (r, width): (CGFloat, CGFloat) in [(77.8, 1.55), (72.6, 0.85)] {
            ctx.stroke(Path(ellipseIn: circle(radius: r)), with: .color(color), lineWidth: width)
        }

        // Optional small accents fit exactly between the two understated rings.
        let variation = stableHash(placeName, salt: 3) % 3
        if variation != 0 {
            for angle in [0.0, .pi] {
                let point = onCircle(angle, radius: 75.2)
                let r: CGFloat = variation == 1 ? 1.15 : 1.4
                if variation == 1 {
                    ctx.fill(Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)), with: .color(color))
                } else {
                    var star = Path()
                    for i in 0..<8 {
                        let theta = CGFloat(i) * .pi / 4
                        let distance = i.isMultiple(of: 2) ? r : r * 0.35
                        let pt = CGPoint(x: point.x + distance * cos(theta), y: point.y + distance * sin(theta))
                        if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                    }
                    star.closeSubpath()
                    ctx.fill(star, with: .color(color))
                }
            }
        }

        let top = fitName(in: ctx, color: color)
        drawArc(top, in: ctx, upper: true)
        let bottom = fitLocation(in: ctx, color: color)
        drawArc(bottom, in: ctx, upper: false)

        if let dateText {
            let date = Text(verbatim: dateText)
                .font(.system(size: 14.2, weight: .heavy, design: .monospaced))
                .tracking(0.65).foregroundColor(color)
            ctx.draw(date, at: CGPoint(x: 80, y: showsSymbolWithDate ? 73 : 80))
            if showsSymbolWithDate { drawSymbol(in: ctx, color: accent, width: 38, y: 102) }
        } else {
            drawSymbol(in: ctx, color: accent, width: 66, y: 80)
        }
    }

    private func circle(radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private func onCircle(_ theta: Double, radius: CGFloat) -> CGPoint {
        CGPoint(x: center.x + radius * cos(theta), y: center.y + radius * sin(theta))
    }

    private struct ArcGlyph {
        let drawing: GraphicsContext.ResolvedText
        let advance: CGFloat
        let isSpace: Bool
    }
    private struct ArcLine {
        let glyphs: [ArcGlyph]
        var width: CGFloat { glyphs.reduce(0) { $0 + $1.advance } }
    }

    /// Measure the actual character advances at the same fixed font size used to draw them.
    /// The ring can accommodate accents and multi-scalar grapheme clusters as a unit.
    private func line(_ string: String, in ctx: GraphicsContext, color: Color, fontSize: CGFloat, upper: Bool) -> ArcLine {
        let weight: Font.Weight = upper ? .bold : .semibold
        let glyphs = string.map { char in
            let text = Text(verbatim: String(char))
                .font(.system(size: fontSize, weight: weight))
                .foregroundColor(color)
            let drawing = ctx.resolve(text)
            let measuredWidth = drawing.measure(in: CGSize(width: 1000, height: 1000)).width
            // Explicit space width prevents the layout engine trimming a lone whitespace glyph.
            let width = char.isWhitespace ? fontSize * 0.28 : measuredWidth
            return ArcGlyph(drawing: drawing, advance: width + fontSize * 0.045, isSpace: char.isWhitespace)
        }
        return ArcLine(glyphs: glyphs)
    }

    private func fit(_ string: String, in ctx: GraphicsContext, color: Color,
                     maxSize: CGFloat, upper: Bool) -> ArcLine? {
        let length = radius * (upper ? topSpan : bottomSpan)
        let largest = line(string, in: ctx, color: color, fontSize: maxSize, upper: upper)
        if largest.width <= length { return largest }
        let smallest = line(string, in: ctx, color: color, fontSize: maxSize * 0.60, upper: upper)
        guard smallest.width <= length else { return nil }
        // Proportional tracking and font metrics scale together; verify the actual result.
        let target = maxSize * length / largest.width
        var low = maxSize * 0.60
        var high = max(low, min(target * 1.015, maxSize))
        var best = smallest
        for _ in 0..<6 {
            let mid = (low + high) / 2
            let candidate = line(string, in: ctx, color: color, fontSize: mid, upper: upper)
            if candidate.width <= length { low = mid; best = candidate } else { high = mid }
        }
        return best
    }

    private func fitName(in ctx: GraphicsContext, color: Color) -> ArcLine {
        let name = normalized(placeName).uppercased()
        func fitted(_ value: String) -> ArcLine? {
            fit(value, in: ctx, color: color, maxSize: 13, upper: true)
        }
        if let full = fitted(name) { return full }
        let compact = [
            ("\\bAND PRESERVE\\b", ""),
            ("\\bMEMORIAL (?:&|AND) MUSEUM\\b", "MEMORIAL"),
            ("\\bAND RECREATION AREA\\b", ""),
            ("\\bHISTORIC SITE\\b", "HIST. SITE"),
            ("\\bNATURE RESERVE\\b", "RESERVE")
        ].reduce(name) { value, replacement in
            value.replacingOccurrences(of: replacement.0, with: replacement.1, options: .regularExpression)
        }
        let shortened = normalized(compact)
        if let shorter = fitted(shortened) { return shorter }
        return fitEllipsis(shortened, in: ctx, color: color, maxSize: 13, upper: true, limit: 34)
    }

    private func fitLocation(in ctx: GraphicsContext, color: Color) -> ArcLine {
        let full = normalized(location)
        if let complete = fit(full, in: ctx, color: color, maxSize: 10.5, upper: false) { return complete }
        let fallback = region.flatMap { $0.isEmpty ? nil : normalized($0) } ?? normalized(country)
        if let regionOnly = fit(fallback, in: ctx, color: color, maxSize: 10.5, upper: false) { return regionOnly }
        return fitEllipsis(fallback, in: ctx, color: color, maxSize: 10.5, upper: false, limit: fallback.count)
    }

    private func normalized(_ string: String) -> String {
        string.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private func fitEllipsis(_ value: String, in ctx: GraphicsContext, color: Color,
                             maxSize: CGFloat, upper: Bool, limit: Int) -> ArcLine {
        var end = max(0, min(value.count, limit) - 1)
        while end > 0 {
            let shortened = String(value.prefix(end)).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
            if let result = fit(shortened, in: ctx, color: color, maxSize: maxSize, upper: upper) { return result }
            end -= 1
        }
        return line("…", in: ctx, color: color, fontSize: maxSize * 0.6, upper: upper)
    }

    private func drawArc(_ text: ArcLine, in ctx: GraphicsContext, upper: Bool) {
        // Upper arc moves clockwise past 12 o'clock; lower arc moves anticlockwise
        // past 6 o'clock. In both cases glyphs read from left to right, never inverted.
        let middle = upper ? -Double.pi / 2 : Double.pi / 2
        let direction = upper ? 1.0 : -1.0
        var advance = -text.width / 2
        for glyph in text.glyphs {
            let theta = middle + direction * Double((advance + glyph.advance / 2) / radius)
            let position = onCircle(theta, radius: radius)
            advance += glyph.advance
            guard !glyph.isSpace else { continue }
            var letter = ctx
            letter.translateBy(x: position.x, y: position.y)
            letter.rotate(by: .radians(theta + direction * .pi / 2))
            letter.draw(glyph.drawing, at: .zero, anchor: .center)
        }
    }

    private func drawSymbol(in ctx: GraphicsContext, color: Color, width: CGFloat, y: CGFloat) {
        var drawing = ctx
        let scale = width / 60
        drawing.translateBy(x: center.x - width / 2, y: y - 22 * scale)
        drawing.scaleBy(x: scale, y: scale)
        drawing.stroke(symbol.engraving, with: .color(color),
                       style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
    }

    /// Remove pinprick-sized flecks from the actual impression, not from its background,
    /// then slightly fade one edge. Both treatments remain deterministic on redrawing.
    private func wear(_ ctx: inout GraphicsContext) {
        var random = stableHash(placeName + "|" + country, salt: 13)
        func unit() -> CGFloat {
            random = random &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(Double(random >> 32) / Double(UInt32.max))
        }
        var specks = Path()
        for _ in 0..<1700 {
            let x = unit() * 160, y = unit() * 160
            let size = 0.16 + unit() * 0.65
            specks.addEllipse(in: CGRect(x: x, y: y, width: size, height: size * 0.65))
        }
        ctx.blendMode = .destinationOut
        ctx.fill(specks, with: .color(.black.opacity(0.62)))
        ctx.fill(Path(CGRect(x: 0, y: 0, width: 160, height: 160)),
                 with: .linearGradient(Gradient(colors: [.black.opacity(0.24), .black.opacity(0.025)]),
                                       startPoint: CGPoint(x: 0, y: 15), endPoint: CGPoint(x: 160, y: 145)))
    }
}

#if DEBUG
/// Twelve sample impressions, showing the same place names in both paper themes.
/// Dates are illustrative, not actual user visits.
struct VisaStampPreviewSheet: View {
    let tone: PassportPaperTone

    private struct Example {
        let name: String
        let region: String?
        let country: String
        let code: String
        let symbol: VisaStampSymbol
        let tilt: Double
        var undated = false
    }

    private let examples: [Example] = [
        .init(name: "Acadia National Park", region: "Maine", country: "United States", code: "US", symbol: .forest, tilt: -4),
        .init(name: "Banff National Park", region: "Alberta", country: "Canada", code: "CA", symbol: .mountain, tilt: 2),
        .init(name: "Þingvellir", region: "Southern Region", country: "Iceland", code: "IS", symbol: .canyon, tilt: -12),
        .init(name: "Mogao Caves", region: "Gansu", country: "China", code: "CN", symbol: .cave, tilt: 5, undated: true),
        .init(name: "Snowdonia National Park", region: "Wales", country: "United Kingdom", code: "GB", symbol: .lake, tilt: -3),
        .init(name: "Cinque Terre", region: "Liguria", country: "Italy", code: "IT", symbol: .coast, tilt: 17),
        .init(name: "Baaj Nwaavjo I'tah Kukveni – Ancestral Footprints of the Grand Canyon National Monument",
              region: "Arizona", country: "United States", code: "US", symbol: .canyon, tilt: 0),
        .init(name: "Denali National Park and Preserve", region: "Alaska", country: "United States", code: "US", symbol: .glacier, tilt: -8),
        .init(name: "One World Trade Center", region: "New York", country: "United States", code: "US", symbol: .skyscraper, tilt: 4),
        .init(name: "Caves and Ice Age Art in the Swabian Jura", region: "Baden-Württemberg", country: "Germany", code: "DE", symbol: .cave, tilt: 0),
        .init(name: "Stari Most", region: "Federation of Bosnia and Herzegovina", country: "Bosnia and Herzegovina",
              code: "BA", symbol: .bridge, tilt: -18, undated: true),
        .init(name: "Iguazú Falls", region: "Misiones", country: "Argentina", code: "AR", symbol: .waterfall, tilt: 7)
    ]

    var body: some View {
        let day = Date(timeIntervalSince1970: 1_654_776_000) // JUN 09 2022
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text("ROAMPASS / VISIT IMPRESSIONS").font(.system(size: 19, weight: .heavy, design: .serif))
                Text(tone == .midnightBlue ? "MIDNIGHT PAPER • 12 STUDIES" : "CREAM PAPER • 12 STUDIES")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.8)
            }
            .foregroundStyle(tone.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 15), count: 3), spacing: 14) {
                ForEach(examples.indices, id: \.self) { i in
                    let example = examples[i]
                    let size = i < 6 ? VisaStamp.standardSize : VisaStamp.largeSize
                    VStack(spacing: 4) {
                        VisaStamp(placeName: example.name, region: example.region, country: example.country,
                                  date: example.undated ? nil : day, symbol: example.symbol,
                                  ink: .forCountry(example.code), rotation: .degrees(example.tilt), size: size)
                            .frame(width: 200, height: 200)
                        Text("\(Int(size)) PT").font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(tone.ink.opacity(0.7))
                    }
                }
            }
        }
        .padding(30)
        .background { PassportPaper(tone: tone) }
        .environment(\.colorScheme, tone == .midnightBlue ? .dark : .light)
    }
}

#Preview("Round visit stamps — cream paper", traits: .sizeThatFitsLayout) {
    VisaStampPreviewSheet(tone: .cream)
}

#Preview("Round visit stamps — midnight paper", traits: .sizeThatFitsLayout) {
    VisaStampPreviewSheet(tone: .midnightBlue)
}

#Preview("Round visit stamps — engraving studies", traits: .sizeThatFitsLayout) {
    LazyVGrid(columns: Array(repeating: GridItem(.fixed(170)), count: 6), spacing: 10) {
        ForEach(VisaStampSymbol.allCases, id: \.self) { symbol in
            VisaStamp(placeName: symbol.rawValue, region: nil, country: "Sample",
                      date: Date(timeIntervalSince1970: 1_654_776_000), symbol: symbol,
                      ink: .graphite, rotation: .zero)
        }
    }
    .padding(16)
    .background { PassportPaper(tone: .cream) }
    .environment(\.colorScheme, .light)
}
#endif
