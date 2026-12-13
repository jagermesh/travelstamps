import Testing
import Foundation
@testable import TrailstampCore

struct VisitResolverTests {
    func t(_ s: Double) -> Date { Date(timeIntervalSince1970: s) }

    func visit(_ place: String, created: Double, updated: Double? = nil, visited: Double? = nil,
               note: String = "", inscription: String = "", seed: Int = 0, id: UUID = UUID()) -> Visit {
        Visit(id: id, placeID: place, visitedAt: visited.map(t), note: note, inscription: inscription,
              stampSeed: seed, createdAt: t(created), updatedAt: t(updated ?? created))
    }

    @Test func emptyInputGivesEmptyOutput() {
        #expect(VisitResolver.resolve([]).isEmpty)
        #expect(VisitResolver.duplicateIDs(in: []).isEmpty)
    }

    @Test func singleVisitIsUnchanged() {
        let v = visit("a", created: 1, visited: 5, note: "n", inscription: "i", seed: 7)
        #expect(VisitResolver.resolve([v]) == [v])
        #expect(VisitResolver.duplicateIDs(in: [v]).isEmpty)
    }

    @Test func primaryIsEarliestCreatedAndKeepsIdAndSeed() {
        let late = visit("a", created: 20, seed: 2)
        let early = visit("a", created: 10, seed: 1)
        let r = VisitResolver.resolve([late, early])
        #expect(r.count == 1)
        #expect(r[0].id == early.id)
        #expect(r[0].stampSeed == 1)
        #expect(r[0].createdAt == t(10))
    }

    @Test func visitedAtIsEarliestNonNil() {
        let a = visit("a", created: 1, visited: nil)
        let b = visit("a", created: 2, visited: 500)
        let c = visit("a", created: 3, visited: 300)
        #expect(VisitResolver.resolve([a, b, c])[0].visitedAt == t(300))
    }

    @Test func visitedAtStaysNilWhenAllNil() {
        let r = VisitResolver.resolve([visit("a", created: 1), visit("a", created: 2)])
        #expect(r[0].visitedAt == nil)
    }

    @Test func noteAndInscriptionAreLongestNonEmpty() {
        let a = visit("a", created: 1, note: "short", inscription: "long inscription")
        let b = visit("a", created: 2, note: "a much longer note", inscription: "tiny")
        let c = visit("a", created: 3, note: "", inscription: "")
        let r = VisitResolver.resolve([a, b, c])[0]
        #expect(r.note == "a much longer note")
        #expect(r.inscription == "long inscription")
    }

    @Test func equalLengthNoteTakesLaterUpdatedAtEvenOnEarlierCreated() {
        let a = visit("a", created: 2, updated: 200, note: "aaaa")
        let b = visit("a", created: 1, updated: 100, note: "bbbb")
        #expect(VisitResolver.resolve([a, b])[0].note == "aaaa")
        #expect(VisitResolver.resolve([b, a])[0].note == "aaaa")
    }

    @Test func equalLengthInscriptionTakesLaterUpdatedAtEvenOnEarlierCreated() {
        let a = visit("a", created: 2, updated: 200, inscription: "aaaa")
        let b = visit("a", created: 1, updated: 100, inscription: "bbbb")
        #expect(VisitResolver.resolve([a, b])[0].inscription == "aaaa")
        #expect(VisitResolver.resolve([b, a])[0].inscription == "aaaa")
    }

    @Test func earlierVisitedAtWinsOverPrimarysLaterOne() {
        let primary = visit("a", created: 1, visited: 500)
        let dup = visit("a", created: 2, visited: 300)
        let r = VisitResolver.resolve([dup, primary])[0]
        #expect(r.id == primary.id)
        #expect(r.visitedAt == t(300))
    }

    @Test func emptyEverywhereStaysEmpty() {
        let r = VisitResolver.resolve([visit("a", created: 1), visit("a", created: 2)])[0]
        #expect(r.note == "" && r.inscription == "")
    }

    @Test func outputIsOrderedByPlaceIDWithOnePerPlace() {
        let vs = [visit("c", created: 1), visit("a", created: 2), visit("b", created: 3), visit("a", created: 4)]
        #expect(VisitResolver.resolve(vs).map(\.placeID) == ["a", "b", "c"])
    }

    @Test func duplicateIDsListsOnlyNonPrimaries() {
        let p = visit("a", created: 1)
        let d1 = visit("a", created: 2)
        let d2 = visit("a", created: 3)
        let other = visit("b", created: 1)
        #expect(Set(VisitResolver.duplicateIDs(in: [d1, other, p, d2])) == [d1.id, d2.id])
    }

    @Test func unknownPlaceVisitsAreKept() {
        let v = visit("wd:not-in-any-catalog", created: 1)
        #expect(VisitResolver.resolve([v]).map(\.id) == [v.id])
    }
}
