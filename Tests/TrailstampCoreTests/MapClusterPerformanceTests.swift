import Testing
import Foundation
@testable import TrailstampCore

/// Map viewport queries on the real bundled catalog.
@Suite(.serialized)
struct MapClusterPerformanceTests {
    static let world = MapBounds(minLatitude: -90, maxLatitude: 90, minLongitude: -180, maxLongitude: 180)

    static func load() throws -> Catalog { try CatalogDataTests.load() }

    @Test func worldBoxWithCellSizeTenClustersAndKeepsEveryPlace() throws {
        let catalog = try Self.load()
        let live = catalog.places.filter { !$0.retired }
        #expect(live.count > 5000)
        let items = catalog.mapItems(in: Self.world, cellSize: 10)
        #expect(!items.isEmpty)
        // 36 x 18 grid cells at most.
        #expect(items.count <= 648)
        #expect(items.count * 10 < live.count)
        #expect(items.reduce(0) { $0 + $1.count } == live.count)
        #expect(items.allSatisfy { ($0.count == 1) == ($0.placeID != nil) })
    }

    @Test func coloradoBoxWithoutClusteringMatchesBruteForce() throws {
        let catalog = try Self.load()
        let box = MapBounds(minLatitude: 37, maxLatitude: 41, minLongitude: -109.05, maxLongitude: -102.05)
        let items = catalog.mapItems(in: box, cellSize: 0)
        let expected = catalog.places.filter {
            !$0.retired && $0.latitude >= 37 && $0.latitude <= 41 && $0.longitude >= -109.05 && $0.longitude <= -102.05
        }
        #expect(expected.count > 10)
        #expect(Set(items.map(\.id)) == Set(expected.map(\.id)))
        #expect(items.count == expected.count)
        #expect(items.allSatisfy { $0.count == 1 && $0.placeID == $0.id })
    }

    @Test func totalCountIsIndependentOfCellSize() throws {
        let catalog = try Self.load()
        let live = catalog.places.filter { !$0.retired }.count
        var itemCounts: [Int] = []
        for size in [2.0, 5, 10] {
            let items = catalog.mapItems(in: Self.world, cellSize: size)
            #expect(items.reduce(0) { $0 + $1.count } == live, "cellSize \(size)")
            itemCounts.append(items.count)
        }
        // Coarser grids never produce more items.
        #expect(itemCounts[0] >= itemCounts[1])
        #expect(itemCounts[1] >= itemCounts[2])
    }

    @Test func worldBoxWithCellSizeFiveAveragesUnderBudgetPerCall() throws {
        let catalog = try Self.load()
        _ = catalog.mapItems(in: Self.world, cellSize: 5)
        let avg = CatalogPerformanceTests.averageMilliseconds(iterations: 200) { _ in
            _ = catalog.mapItems(in: Self.world, cellSize: 5)
        }
        #expect(avg < 6, "average \(avg) ms per call")
    }
}
