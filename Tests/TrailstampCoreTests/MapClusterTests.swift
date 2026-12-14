import Testing
import Foundation
@testable import TrailstampCore

struct MapClusterTests {
    typealias F = TestFixtures

    static func pl(_ id: String, _ lat: Double, _ lon: Double, _ kind: String = "national",
                   feat: Bool = true, retired: Bool = false) -> String {
        var extra = ""
        if !feat { extra += ",\"feat\":false" }
        if retired { extra += ",\"retired\":true" }
        return "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\"US\"],\"kind\":\"\(kind)\","
            + "\"subtype\":\"x\",\"biome\":\"forest\",\"latitude\":\(lat),\"longitude\":\(lon)\(extra)}"
    }

    static func cat(_ places: [String]) throws -> Catalog { try F.catalog(places: places) }

    static let world = MapBounds(minLatitude: -90, maxLatitude: 90, minLongitude: -180, maxLongitude: 180)

    static func box(_ lat0: Double, _ lat1: Double, _ lon0: Double, _ lon1: Double) -> MapBounds {
        MapBounds(minLatitude: lat0, maxLatitude: lat1, minLongitude: lon0, maxLongitude: lon1)
    }

    static func ids(_ items: [MapItem]) -> [String] { items.map(\.id) }

    // MARK: Box

    @Test func onlyPlacesInsideTheBoxAreReturned() throws {
        let c = try Self.cat([Self.pl("in1", 10, 10), Self.pl("in2", 20, 30), Self.pl("outLat", 50, 20), Self.pl("outLon", 15, -40)])
        let items = c.mapItems(in: Self.box(0, 30, 0, 40), cellSize: 0)
        #expect(Set(Self.ids(items)) == ["in1", "in2"])
    }

    @Test func boxBoundaryIsInclusive() throws {
        let c = try Self.cat([Self.pl("sw", 0, 0), Self.pl("ne", 10, 20), Self.pl("nw", 10, 0), Self.pl("se", 0, 20),
                              Self.pl("justOut", 10.001, 20)])
        let items = c.mapItems(in: Self.box(0, 10, 0, 20), cellSize: 0)
        #expect(Set(Self.ids(items)) == ["sw", "ne", "nw", "se"])
    }

    @Test func antimeridianBoxIncludesBothSides() throws {
        let c = try Self.cat([Self.pl("e175", 0, 175), Self.pl("w175", 0, -175), Self.pl("e170", 0, 170),
                              Self.pl("w170", 0, -170), Self.pl("zero", 0, 0), Self.pl("e100", 0, 100),
                              Self.pl("w100", 0, -100), Self.pl("dateline", 0, 180), Self.pl("dateline2", 0, -180)])
        let items = c.mapItems(in: Self.box(-10, 10, 170, -170), cellSize: 0)
        #expect(Set(Self.ids(items)) == ["e175", "w175", "e170", "w170", "dateline", "dateline2"])
    }

    @Test func nothingInBoxGivesEmptyResult() throws {
        let c = try Self.cat([Self.pl("a", 10, 10)])
        #expect(c.mapItems(in: Self.box(40, 50, 40, 50), cellSize: 5) == [])
    }

    @Test func emptyCatalogGivesEmptyResult() throws {
        let c = try F.catalog(places: [])
        #expect(c.mapItems(in: Self.world, cellSize: 5) == [])
        #expect(c.mapItems(in: Self.world, cellSize: 0) == [])
    }

    // MARK: Filters

    @Test func retiredPlacesAreExcluded() throws {
        let c = try Self.cat([Self.pl("live", 10, 10), Self.pl("gone", 10.5, 10.5, retired: true)])
        let items = c.mapItems(in: Self.world, cellSize: 0)
        #expect(Self.ids(items) == ["live"])
        let clustered = c.mapItems(in: Self.world, cellSize: 10)
        #expect(clustered.count == 1)
        #expect(clustered[0].count == 1)
        #expect(clustered[0].placeID == "live")
    }

    @Test func kindsFilterKeepsOnlyRequestedKinds() throws {
        let c = try Self.cat([Self.pl("n", 1, 1, "national"), Self.pl("r", 2, 2, "regional"),
                              Self.pl("p", 3, 3, "protected"), Self.pl("l", 4, 4, "landmark")])
        #expect(Set(Self.ids(c.mapItems(in: Self.world, cellSize: 0, kinds: [.national, .landmark]))) == ["n", "l"])
        #expect(Self.ids(c.mapItems(in: Self.world, cellSize: 0, kinds: [.protected])) == ["p"])
        #expect(c.mapItems(in: Self.world, cellSize: 0, kinds: nil).count == 4)
        #expect(c.mapItems(in: Self.world, cellSize: 0).count == 4)
    }

    @Test func kindsFilterAppliesBeforeClustering() throws {
        let c = try Self.cat([Self.pl("n", 1, 1, "national"), Self.pl("r", 2, 2, "regional")])
        let items = c.mapItems(in: Self.world, cellSize: 10, kinds: [.national])
        #expect(items.count == 1)
        #expect(items[0].count == 1)
        #expect(items[0].placeID == "n")
        #expect(items[0].id == "n")
    }

    @Test func kindsFilterWithNoMatchGivesEmpty() throws {
        let c = try Self.cat([Self.pl("n", 1, 1, "national")])
        #expect(c.mapItems(in: Self.world, cellSize: 0, kinds: [.landmark]) == [])
    }

    @Test func featuredOnlyDropsNonFeaturedPlaces() throws {
        let c = try Self.cat([Self.pl("f", 1, 1), Self.pl("nf", 2, 2, feat: false)])
        #expect(Self.ids(c.mapItems(in: Self.world, cellSize: 0, featuredOnly: true)) == ["f"])
        #expect(Set(Self.ids(c.mapItems(in: Self.world, cellSize: 0, featuredOnly: false))) == ["f", "nf"])
        #expect(Set(Self.ids(c.mapItems(in: Self.world, cellSize: 0))) == ["f", "nf"])
    }

    // MARK: Clustering

    @Test func singlePlaceInCellIsASingleItem() throws {
        let c = try Self.cat([Self.pl("solo", 12.5, 33.25, "landmark")])
        let items = c.mapItems(in: Self.world, cellSize: 10)
        #expect(items.count == 1)
        let i = items[0]
        #expect(i.id == "solo")
        #expect(i.placeID == "solo")
        #expect(i.count == 1)
        #expect(i.visitedCount == 0)
        #expect(i.kind == .landmark)
        #expect(i.latitude == 12.5)
        #expect(i.longitude == 33.25)
    }

    @Test func severalPlacesInOneCellFormACluster() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 13, 15), Self.pl("c", 19, 19), Self.pl("far", 45, 45)])
        let items = c.mapItems(in: Self.world, cellSize: 10)
        #expect(items.count == 2)
        let cluster = try #require(items.first { $0.count == 3 })
        #expect(cluster.placeID == nil)
        #expect(cluster.id == "cluster:1:1")
        let single = try #require(items.first { $0.count == 1 })
        #expect(single.placeID == "far")
    }

    @Test func clusterPositionIsTheMeanOfItsMembers() throws {
        let c = try Self.cat([Self.pl("a", 11, 12), Self.pl("b", 13, 16), Self.pl("c", 18, 11)])
        let items = c.mapItems(in: Self.world, cellSize: 10)
        #expect(items.count == 1)
        #expect(abs(items[0].latitude - 14) < 1e-9)
        #expect(abs(items[0].longitude - 13) < 1e-9)
    }

    @Test func clusterKindIsTheMostFrequentMemberKind() throws {
        let c = try Self.cat([Self.pl("a", 11, 11, "landmark"), Self.pl("b", 12, 12, "protected"),
                              Self.pl("c", 13, 13, "protected")])
        let items = c.mapItems(in: Self.world, cellSize: 10)
        #expect(items.count == 1)
        #expect(items[0].kind == .protected)
    }

    @Test func clusterKindTieGoesToTheEarlierKindInRawOrder() throws {
        // Only pairs where declaration order and alphabetical order agree (national first).
        let nr = try Self.cat([Self.pl("a", 11, 11, "regional"), Self.pl("b", 12, 12, "national")])
        #expect(nr.mapItems(in: Self.world, cellSize: 10)[0].kind == .national)
        let np = try Self.cat([Self.pl("a", 11, 11, "protected"), Self.pl("b", 12, 12, "national")])
        #expect(np.mapItems(in: Self.world, cellSize: 10)[0].kind == .national)
    }

    @Test func clusterIdsUseFloorOfCoordinateOverCellSize() throws {
        let pos = try Self.cat([Self.pl("a", 25, 15), Self.pl("b", 26, 16)])
        #expect(Self.ids(pos.mapItems(in: Self.world, cellSize: 10)) == ["cluster:1:2"])
        // Negative coordinates floor away from zero: lon -15 -> -2, lat -5 -> -1.
        let neg = try Self.cat([Self.pl("a", -5, -15), Self.pl("b", -6, -14)])
        #expect(Self.ids(neg.mapItems(in: Self.world, cellSize: 10)) == ["cluster:-2:-1"])
    }

    @Test func idsAreDeterministicAcrossCallsAndInputOrder() throws {
        let places = [Self.pl("a", 11, 11), Self.pl("b", 12, 12), Self.pl("c", 45, 45), Self.pl("d", 46, 46), Self.pl("e", -30, 80)]
        let c1 = try Self.cat(places)
        let c2 = try Self.cat(places.reversed())
        let first = c1.mapItems(in: Self.world, cellSize: 10)
        #expect(first == c1.mapItems(in: Self.world, cellSize: 10))
        #expect(first == c2.mapItems(in: Self.world, cellSize: 10))
        #expect(Set(Self.ids(first)) == ["cluster:1:1", "cluster:4:4", "e"])
    }

    @Test func cellMembershipDoesNotDependOnTheBox() throws {
        // 9.9 and 10.1 sit in different cells of size 10 even if the box starts at 9.5.
        let c = try Self.cat([Self.pl("left", 5, 9.9), Self.pl("right", 5, 10.1)])
        let items = c.mapItems(in: Self.box(0, 10, 9.5, 30), cellSize: 10)
        #expect(items.count == 2)
        #expect(items.allSatisfy { $0.count == 1 })
    }

    @Test func clusterKeepsItsIdWhenTheBoxMovesAndDropsOutsideMembers() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 12, 15), Self.pl("c", 13, 19)])
        let all = c.mapItems(in: Self.box(0, 20, 0, 20), cellSize: 10)
        #expect(Self.ids(all) == ["cluster:1:1"])
        #expect(all[0].count == 3)
        // Box edge cuts through the cell: only a and b remain, same cell id, centroid of the two.
        let part = c.mapItems(in: Self.box(0, 20, 0, 16), cellSize: 10)
        #expect(Self.ids(part) == ["cluster:1:1"])
        #expect(part[0].count == 2)
        #expect(abs(part[0].longitude - 13) < 1e-9)
        // Only one member left: it becomes a single item.
        let one = c.mapItems(in: Self.box(0, 20, 0, 12), cellSize: 10)
        #expect(Self.ids(one) == ["a"])
        #expect(one[0].count == 1)
    }

    @Test func countsAddUpToPlacesInsideTheBox() throws {
        let c = try Self.cat((0..<30).map { Self.pl("p\($0)", Double($0) * 1.7 - 20, Double($0) * 3.1 - 50) })
        for size in [1.0, 5, 20, 90] {
            let items = c.mapItems(in: Self.world, cellSize: size)
            #expect(items.reduce(0) { $0 + $1.count } == 30, "cellSize \(size)")
        }
    }

    // MARK: cellSize <= 0

    @Test func nonPositiveCellSizeMeansNoClustering() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 11.001, 11.001), Self.pl("c", 12, 12)])
        for size in [0.0, -1, -50] {
            let items = c.mapItems(in: Self.world, cellSize: size)
            #expect(items.count == 3, "cellSize \(size)")
            #expect(items.allSatisfy { $0.count == 1 && $0.placeID == $0.id })
            #expect(Set(Self.ids(items)) == ["a", "b", "c"])
        }
    }

    // MARK: Visited

    @Test func visitedCountCountsVisitedMembers() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 12, 12), Self.pl("c", 13, 13), Self.pl("s", 45, 45),
                              Self.pl("t", 60, 60)])
        let items = c.mapItems(in: Self.world, cellSize: 10, visited: ["a", "c", "s", "unknown", "outsideAnything"])
        let cluster = try #require(items.first { $0.count == 3 })
        #expect(cluster.visitedCount == 2)
        #expect(cluster.visitedCount > 0)
        let s = try #require(items.first { $0.id == "s" })
        #expect(s.visitedCount == 1)
        let t = try #require(items.first { $0.id == "t" })
        #expect(t.visitedCount == 0)
    }

    @Test func visitedCountDefaultsToZero() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 12, 12)])
        #expect(c.mapItems(in: Self.world, cellSize: 10).map(\.visitedCount) == [0])
        #expect(c.mapItems(in: Self.world, cellSize: 0).map(\.visitedCount) == [0, 0])
    }

    @Test func visitedPlacesOutsideTheBoxDoNotCount() throws {
        let c = try Self.cat([Self.pl("in", 5, 5), Self.pl("out", 50, 50)])
        let items = c.mapItems(in: Self.box(0, 10, 0, 10), cellSize: 0, visited: ["out"])
        #expect(Self.ids(items) == ["in"])
        #expect(items[0].visitedCount == 0)
    }

    @Test func visitedClusterStaysAClusterWhenAllMembersAreVisited() throws {
        let c = try Self.cat([Self.pl("a", 11, 11), Self.pl("b", 12, 12)])
        let items = c.mapItems(in: Self.world, cellSize: 10, visited: ["a", "b"])
        #expect(items.count == 1)
        #expect(items[0].count == 2)
        #expect(items[0].visitedCount == 2)
        #expect(items[0].placeID == nil)
    }

    // MARK: Order

    @Test func resultIsSortedByLatitudeLongitudeThenId() throws {
        let c = try Self.cat([Self.pl("b", 5, 9), Self.pl("a", 5, 9), Self.pl("z", 5, 3), Self.pl("y", 1, 50), Self.pl("x", 7, -20)])
        let items = c.mapItems(in: Self.world, cellSize: 0)
        #expect(Self.ids(items) == ["y", "z", "a", "b", "x"])
    }

    // MARK: mapExtent

    @Test func extentOfNoIdsIsNil() throws {
        let c = try Self.cat([Self.pl("a", 1, 1)])
        #expect(c.mapExtent(of: []) == nil)
    }

    @Test func extentOfUnknownIdsIsNil() throws {
        let c = try Self.cat([Self.pl("a", 1, 1)])
        #expect(c.mapExtent(of: ["nope", "wd:nothing"]) == nil)
    }

    @Test func extentOfRetiredOnlyIsNil() throws {
        let c = try Self.cat([Self.pl("gone", 1, 1, retired: true)])
        #expect(c.mapExtent(of: ["gone"]) == nil)
    }

    @Test func extentOfOnePlaceIsItsPoint() throws {
        let c = try Self.cat([Self.pl("a", 12.5, -33.25)])
        let e = try #require(c.mapExtent(of: ["a"]))
        #expect(e.minLatitude == 12.5 && e.maxLatitude == 12.5)
        #expect(e.minLongitude == -33.25 && e.maxLongitude == -33.25)
    }

    @Test func extentIsTheBoundingBoxOfTheGivenPlacesOnly() throws {
        let c = try Self.cat([Self.pl("a", 10, 20), Self.pl("b", -5, 40), Self.pl("c", 30, -15), Self.pl("other", 80, 170)])
        let e = try #require(c.mapExtent(of: ["a", "b", "c"]))
        #expect(e.minLatitude == -5 && e.maxLatitude == 30)
        #expect(e.minLongitude == -15 && e.maxLongitude == 40)
    }

    @Test func extentIgnoresRetiredAndUnknownIds() throws {
        let c = try Self.cat([Self.pl("a", 10, 20), Self.pl("b", 12, 25), Self.pl("gone", 70, 100, retired: true)])
        let e = try #require(c.mapExtent(of: ["a", "b", "gone", "wd:nope"]))
        #expect(e.minLatitude == 10 && e.maxLatitude == 12)
        #expect(e.minLongitude == 20 && e.maxLongitude == 25)
    }

    @Test func extentContainsEveryRequestedPlaceInMapItems() throws {
        let c = try Self.cat([Self.pl("a", 10, 20), Self.pl("b", -5, 40), Self.pl("c", 30, -15)])
        let e = try #require(c.mapExtent(of: ["a", "b", "c"]))
        #expect(Set(Self.ids(c.mapItems(in: e, cellSize: 0))) == ["a", "b", "c"])
    }
}
