import Testing
import Foundation
@testable import RoampassCore

// Generic pictures of one kind must not come one after another in a list (owner: "places whose generic pictures are of the same kind must not
// go in a row"). A pure reordering step over an already ordered list; it knows nothing about art, places or the catalog.
//
// Core API assumed (plain Swift, no UI; in a new file Roampass/Core/ArtSpread.swift):
//
//   enum ArtSpread {
//       /// How far ahead of the head of the remaining list a different item is looked for.
//       static let window = 8
//       static func spread<T>(_ items: [T], after: String? = nil, key: (T) -> String?) -> [T]
//   }
//
//  - `key(item)` is the identity of the generic picture the place resolves to; `nil` (own illustration, code-drawn art) never conflicts with anything,
//    not even another nil, and is an acceptable "different" neighbour.
//  - `after` is the last key of the previous page: the first slot avoids it the same way.
//  - Algorithm pinned by the tests (greedy, deterministic, no randomness or clock): repeat while items remain: take the head of the remaining list; if its
//    key is non-nil and equals the key of the item placed last (`after` for the first slot), look at the next `window` items (offsets 1...window)
//    and take the FIRST one whose key differs; if there is none, keep the head. The result is a permutation of the input, an already fine list comes back
//    unchanged, the relative order of items with the same key is kept, and no item moves more than `window` positions later.
struct ArtSpreadTests {
    private struct Item: Equatable { let id: Int; let key: String? }

    private static func items(_ keys: String...) -> [Item] { items(keys) }
    private static func items(_ keys: [String]) -> [Item] {
        keys.enumerated().map { Item(id: $0.offset, key: $0.element == "-" ? nil : $0.element) }
    }
    private static func spread(_ list: [Item], after: String? = nil) -> [Item] { ArtSpread.spread(list, after: after, key: \.key) }
    /// The keys of a result as a compact string ("-" for nil).
    private static func keys(_ list: [Item]) -> String { list.map { $0.key ?? "-" }.joined() }

    /// The specification written as plainly as possible.
    private static func oracle(_ list: [Item], after: String?) -> [Item] {
        var remaining = list, out: [Item] = [], previous = after
        while !remaining.isEmpty {
            var index = 0
            if let p = previous, remaining[0].key == p, remaining.count > 1 {
                if let j = (1...min(ArtSpread.window, remaining.count - 1)).first(where: { remaining[$0].key != p }) { index = j }
            }
            let item = remaining.remove(at: index)
            out.append(item)
            previous = item.key
        }
        return out
    }

    private struct Rng { var s: UInt64; mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; return Int((s >> 33) % UInt64(n)) } }

    // MARK: The window

    @Test func theWindowIsEight() { #expect(ArtSpread.window == 8) }

    // MARK: Basic behaviour

    @Test func emptySingleAndFineListsAreReturnedUnchanged() {
        #expect(Self.spread([]).isEmpty)
        #expect(Self.spread(Self.items("A")) == Self.items("A"))
        for k in ["AB", "ABAB", "ABCABC", "A-A", "A--A", "---", "A-A-B", "ABCDEFGH"] {
            let l = Self.items(k.map(String.init))
            #expect(Self.spread(l) == l, "\(k)")
        }
    }

    @Test func aRepeatedKeyIsSeparatedByTheNextDifferentOne() {
        #expect(Self.keys(Self.spread(Self.items("A", "A", "B"))) == "ABA")
        #expect(Self.keys(Self.spread(Self.items("A", "A", "A", "B", "B"))) == "ABABA")
        #expect(Self.keys(Self.spread(Self.items("A", "A", "B", "B"))) == "ABAB")
    }

    @Test func theFirstDifferentItemIsTheOneThatMovesForward() {
        // A A C B B: the head conflicts at slot 2; C is the first different item, then B B follow (B B conflict, nothing left to pull).
        let r = Self.spread(Self.items("A", "A", "C", "B", "B"))
        #expect(Self.keys(r) == "ACABB", "\(Self.keys(r))")
        #expect(r.map(\.id) == [0, 2, 1, 3, 4], "the pulled item is the first different one; the rest keep their order")
    }

    @Test func aNilKeyNeverConflictsAndIsAGoodSeparator() {
        #expect(Self.keys(Self.spread(Self.items("-", "-", "-"))) == "---")
        #expect(Self.keys(Self.spread(Self.items("A", "A", "-"))) == "A-A")
        #expect(Self.keys(Self.spread(Self.items("A", "-", "-", "A"))) == "A--A")
    }

    @Test func theFirstSlotAvoidsTheKeyOfThePreviousPage() {
        #expect(Self.keys(Self.spread(Self.items("A", "B"), after: "A")) == "BA")
        #expect(Self.keys(Self.spread(Self.items("A", "A", "B"), after: "A")) == "BAA")
        #expect(Self.keys(Self.spread(Self.items("B", "A"), after: "A")) == "BA", "already fine")
        #expect(Self.keys(Self.spread(Self.items("A", "B"), after: nil)) == "AB")
        #expect(Self.keys(Self.spread(Self.items("A", "B"), after: "Z")) == "AB", "an unrelated key changes nothing")
        // The window counts from the head also for the first slot: B at offset 8 is pulled, at offset 9 it is not.
        let eightA = Self.spread(Self.items(Array(repeating: "A", count: 8) + ["B"]), after: "A")
        #expect(Self.keys(eightA) == "B" + String(repeating: "A", count: 8), "B is 8 ahead of the head: pulled to the first slot")
        let nineA = Self.spread(Self.items(Array(repeating: "A", count: 9) + ["B"]), after: "A")
        #expect(Self.keys(nineA) == "AB" + String(repeating: "A", count: 8), "B is 9 ahead of the head: the head stays first, then B is within reach")
        // One item with a non-nil `after`: nothing to choose from, it is returned as is (equal or not).
        #expect(Self.keys(Self.spread(Self.items("A"), after: "A")) == "A")
        #expect(Self.keys(Self.spread(Self.items("B"), after: "A")) == "B")
        #expect(Self.keys(Self.spread(Self.items("-"), after: "A")) == "-")
        // Nothing different within reach: the head stays even though it repeats `after`.
        #expect(Self.keys(Self.spread(Self.items("A", "A", "A"), after: "A")) == "AAA")
    }

    // MARK: The window is exact

    @Test func aDifferentItemExactlyEightAheadIsPulledAndNineAheadIsNot() {
        // The first A is placed with no previous item. With 9 A then B, the second A is the head and B is 8 ahead of it (offset 8): pulled at once.
        // With 10 A then B, B is 9 ahead of the second head: out of reach, so one more A is placed and B is then 8 ahead.
        let eight = Self.spread(Self.items(Array(repeating: "A", count: 9) + ["B"]))
        #expect(Self.keys(eight) == "AB" + String(repeating: "A", count: 8), "B is 8 ahead of the second head: pulled at once")
        let nine = Self.spread(Self.items(Array(repeating: "A", count: 10) + ["B"]))
        #expect(Self.keys(nine) == "AAB" + String(repeating: "A", count: 8), "B is 9 ahead of the second head: one more A first")
    }

    @Test func aRunLongerThanTheWindowKeepsItsExtrasInOriginalOrder() {
        let l = Self.items(Array(repeating: "A", count: 12) + ["B"])
        let r = Self.spread(l)
        #expect(Self.keys(r) == "AAAAB" + String(repeating: "A", count: 8))
        #expect(r.filter { $0.key == "A" }.map(\.id) == Array(0..<12), "the A items keep their order")
        // Two different items far apart: each is pulled when it comes into reach.
        let two = Self.spread(Self.items(Array(repeating: "A", count: 20) + ["B", "C"]))
        #expect(two.filter { $0.key == "A" }.map(\.id) == Array(0..<20))
    }

    // MARK: Invariants over random lists

    @Test func theResultMatchesTheSpecificationOnRandomLists() {
        var rng = Rng(s: 20_261_217)
        for round in 0..<400 {
            let n = rng.next(61)
            let alphabet = 1 + rng.next(4)
            let list = (0..<n).map { Item(id: $0, key: rng.next(alphabet + 1) == alphabet ? nil : "K\(rng.next(alphabet))") }
            let after: String? = rng.next(3) == 0 ? "K\(rng.next(alphabet))" : nil
            let got = Self.spread(list, after: after)
            #expect(got == Self.oracle(list, after: after), "round \(round): \(Self.keys(list)) after \(after ?? "nil") -> \(Self.keys(got))")
            // Permutation.
            #expect(got.map(\.id).sorted() == Array(0..<n), "round \(round): nothing lost or duplicated")
            // Same-key order kept.
            for k in Set(list.compactMap(\.key)) {
                let ids = got.filter { $0.key == k }.map(\.id)
                #expect(ids == ids.sorted(), "round \(round): \(k) keeps its order")
            }
            // No item moves more than `window` positions later.
            for (newIndex, item) in got.enumerated() { #expect(newIndex - item.id <= ArtSpread.window, "round \(round): item \(item.id) moved to \(newIndex)") }
            // Deterministic.
            #expect(Self.spread(list, after: after) == got)
        }
    }

    @Test func aSpreadPageEndsAndThePageAfterItStartsWithADifferentKey() {
        let page1 = Self.spread(Self.items("A", "A", "B", "A", "C"))
        let last = page1.last?.key
        let page2 = Self.spread(Self.items("A", "B", "A", "C"), after: last)
        #expect(page2.first?.key != last, "\(Self.keys(page1)) | \(Self.keys(page2))")
    }

    // MARK: Cost

    @Test func aHundredThousandItemsAreSpreadInLinearTime() {
        var rng = Rng(s: 5)
        let list = (0..<100_000).map { Item(id: $0, key: "K\(rng.next(5))") }
        let t0 = CatalogPerformanceTests.cpuNanoseconds()
        let r = Self.spread(list)
        let ms = Double(CatalogPerformanceTests.cpuNanoseconds() - t0) / 1e6
        #expect(r.count == list.count && Set(r.map(\.id)).count == list.count)
        #expect(ms < 1_000, "100,000 items took \(ms) ms of CPU (about 8 steps per item, no quadratic remove)")
    }
}
