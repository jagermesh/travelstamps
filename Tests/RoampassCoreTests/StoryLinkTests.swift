import Testing
import Foundation
@testable import RoampassCore

/// The URL the app opens for a travel story (owner: "add ref=roampass&pid=<place id> to the URL everywhere"). Stored `Story.url` stays the
/// bloggers's plain https URL; the link adds two query items so the blogger can see where visits come from.
///
/// Core API assumed (extension of `Story`, plain Swift): `func linkURL(forPlaceID placeID: String) -> URL` (non-optional, never crashes).
/// DECISIONS pinned here:
///  - The result is the story URL with `ref=roampass` and `pid=<placeID>` appended AFTER every other query item, in that order (ref, then pid).
///  - Existing items keep their order and values. An existing `ref` or `pid` item (the key compared exactly, case-sensitive: `REF` is another key)
///    is REMOVED and the fresh pair is appended at the end: no key is ever repeated.
///  - The id is percent-encoded so it round-trips exactly: parsing the query (URLComponents or splitting on "&" and "=" and decoding) gives pid ==
///    the id, and no character of the id can start another parameter. The raw pid value never contains an unencoded `&`, `=`, `#`, `+`, space or
///    `%` that is not an escape. Whether ":" is written plainly (`wd:Q68155`, what URLComponents does) or as `%3A` is NOT pinned: both read back
///    the same; the tests accept either.
///  - Scheme, host, port, path (a trailing slash included) and the fragment are unchanged; the fragment stays at the very end.
///  - Pure: the same story and id give the same URL. `Story.url` itself is never modified (Story is a value).
struct StoryLinkTests {
    private static func story(_ url: String) -> Story {
        Story(title: "T", author: "A", url: URL(string: url)!, lang: nil)
    }

    private static func link(_ url: String, _ id: String) -> URL { story(url).linkURL(forPlaceID: id) }

    private static func items(_ u: URL) -> [URLQueryItem] { URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems ?? [] }

    private static func pairs(_ u: URL) -> [(String, String?)] { items(u).map { ($0.name, $0.value) } }

    /// The query split by hand ("&" then the first "="), decoding each part: what a simple server-side parser would see.
    private static func rawPairs(_ u: URL) -> [(String, String)] {
        guard let q = URLComponents(url: u, resolvingAgainstBaseURL: false)?.percentEncodedQuery, !q.isEmpty else { return [] }
        return q.split(separator: "&", omittingEmptySubsequences: false).map { part in
            let kv = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            let key = String(kv[0]).removingPercentEncoding ?? String(kv[0])
            let raw = kv.count > 1 ? String(kv[1]) : ""
            return (key, raw.removingPercentEncoding ?? raw)
        }
    }

    // MARK: The plain case

    @Test func aPlainURLGetsRefAndPidInThatOrder() {
        let u = Self.link("https://everymilestory.com/trips/schwyz/", "wd:Q68155")
        let s = u.absoluteString
        #expect(s == "https://everymilestory.com/trips/schwyz/?ref=roampass&pid=wd:Q68155" || s == "https://everymilestory.com/trips/schwyz/?ref=roampass&pid=wd%3AQ68155", "\(s)")
        #expect(Self.pairs(u).map(\.0) == ["ref", "pid"] && Self.pairs(u).map(\.1) == ["roampass", "wd:Q68155"])
    }

    @Test func theIDRoundTripsForTheRealIDForms() {
        for id in ["wd:Q68155", "wd:Q1", "tsp:some-slug-2", "wd:Q169962_spring", "tsp:slug.with.dots", "tsp:ünï", "wd:Q10/extra"] {
            let u = Self.link("https://x.example/a", id)
            #expect(Self.items(u).first { $0.name == "pid" }?.value == id, "\(id) -> \(u)")
            #expect(Self.rawPairs(u).last?.1 == id && Self.rawPairs(u).last?.0 == "pid", "\(id): hand-split query")
        }
    }

    // MARK: Existing query items

    @Test func existingItemsAreKeptInOrderAndTheNewOnesComeAfterThem() {
        let u = Self.link("https://x.example/p?utm_source=a&z=1&b=2", "wd:Q7")
        #expect(Self.pairs(u).map(\.0) == ["utm_source", "z", "b", "ref", "pid"])
        #expect(Self.pairs(u).map(\.1) == ["a", "1", "2", "roampass", "wd:Q7"])
    }

    @Test func existingValuesStayDecodedTheSame() {
        let u = Self.link("https://x.example/p?q=a%20b&x=%26%3D&empty=&flag", "wd:Q7")
        let m = Dictionary(Self.items(u).map { ($0.name, $0.value) }, uniquingKeysWith: { a, _ in a })
        #expect(m["q"] == "a b" && m["x"] == "&=" && m["empty"] == "" && m["ref"] == "roampass" && m["pid"] == "wd:Q7")
        #expect(Self.items(u).map(\.name) == ["q", "x", "empty", "flag", "ref", "pid"])
    }

    @Test func anExistingRefOrPidIsReplacedNotDuplicated() {
        let u = Self.link("https://x.example/p?a=1&ref=other&pid=old&b=2", "wd:Q7")
        #expect(Self.pairs(u).map(\.0) == ["a", "b", "ref", "pid"], "old ref and pid removed, fresh pair at the end")
        #expect(Self.pairs(u).map(\.1) == ["1", "2", "roampass", "wd:Q7"])
        for key in ["ref", "pid"] { #expect(Self.items(u).filter { $0.name == key }.count == 1, "\(key) once") }
        let twice = Self.link("https://x.example/p?ref=a&ref=b&pid=c&pid=d", "wd:Q7")
        #expect(Self.pairs(twice).map(\.0) == ["ref", "pid"] && Self.pairs(twice).map(\.1) == ["roampass", "wd:Q7"])
    }

    /// Percent-escaped existing values stay escaped byte for byte in the raw query string (the string a server sees), not only after decoding.
    @Test func existingEscapedValuesKeepTheirRawForm() {
        let u = Self.link("https://x.example/p?q=a%20b&x=%26%3D&utm=%E2%9C%93", "wd:Q7")
        let raw = URLComponents(url: u, resolvingAgainstBaseURL: false)?.percentEncodedQuery ?? ""
        #expect(raw.hasPrefix("q=a%20b&x=%26%3D&utm=%E2%9C%93&ref=roampass&pid="), "raw query: \(raw)")
    }

    /// A key written with escapes is still that key: `r%65f` is `ref`, so it is replaced like a plain one (no repeated key for a server that decodes).
    @Test func aPercentEncodedRefOrPidKeyIsReplacedToo() {
        let u = Self.link("https://x.example/p?a=1&r%65f=other&p%69d=old", "wd:Q7")
        #expect(Self.pairs(u).map(\.0) == ["a", "ref", "pid"] && Self.pairs(u).map(\.1) == ["1", "roampass", "wd:Q7"], "\(u)")
        #expect(Self.rawPairs(u).map(\.0) == ["a", "ref", "pid"], "a naive decoding parser sees each key once")
    }

    /// An input query with a bare `pid` (no value, no "=") or `ref=` (empty) is still removed and replaced.
    @Test func aBarePidOrAnEmptyRefIsReplaced() {
        for q in ["pid", "?pid", "ref=&pid", "pid&ref", "a=1&pid"] {
            let u = Self.link("https://x.example/p?\(q.hasPrefix("?") ? String(q.dropFirst()) : q)", "wd:Q7")
            #expect(Self.items(u).filter { $0.name == "pid" }.map(\.value) == ["wd:Q7"] && Self.items(u).filter { $0.name == "ref" }.map(\.value) == ["roampass"], "\(q) -> \(u)")
        }
        let onlyPid = Self.link("https://x.example/p?pid", "wd:Q7")
        #expect(Self.pairs(onlyPid).map(\.0) == ["ref", "pid"])
    }

    @Test func keysAreMatchedExactly() {
        let u = Self.link("https://x.example/p?REF=keep&Pid=keep2&reference=x", "wd:Q7")
        #expect(Self.pairs(u).map(\.0) == ["REF", "Pid", "reference", "ref", "pid"], "other spellings are other keys")
    }

    // MARK: Fragment, scheme, host, path

    @Test func theFragmentStaysAtTheEnd() {
        let u = Self.link("https://x.example/p?q=1#section-2", "wd:Q7")
        #expect(u.fragment == "section-2" && u.absoluteString.hasSuffix("#section-2"))
        #expect(Self.pairs(u).map(\.0) == ["q", "ref", "pid"])
        let noQuery = Self.link("https://x.example/p#top", "wd:Q7")
        #expect(noQuery.fragment == "top" && noQuery.absoluteString.hasSuffix("#top") && Self.pairs(noQuery).map(\.0) == ["ref", "pid"])
        let empty = Self.link("https://x.example/p?#frag", "wd:Q7")
        #expect(empty.fragment == "frag" && Self.pairs(empty).map(\.0) == ["ref", "pid"])
    }

    @Test func schemeHostPortAndPathAreUnchanged() {
        for original in ["https://everymilestory.com/trips/schwyz-a-quiet-town/", "https://x.example/a/b/c", "https://x.example", "https://x.example/", "https://sub.x.example:8443/p/q/?k=v#f",
                         "https://x.example/a%20b/c%2Fd", "https://x.example/ünï/"] {
            let o = URLComponents(url: URL(string: original)!, resolvingAgainstBaseURL: false)!
            let u = URLComponents(url: Self.link(original, "wd:Q7"), resolvingAgainstBaseURL: false)!
            #expect(u.scheme == "https" && u.host == o.host && u.port == o.port && u.percentEncodedPath == o.percentEncodedPath && u.user == nil, "\(original)")
        }
        // (URL.path drops a trailing slash, so the path is read from URLComponents.)
        func path(_ u: URL) -> String { URLComponents(url: u, resolvingAgainstBaseURL: false)?.path ?? "" }
        #expect(path(Self.link("https://x.example/trips/s/", "wd:Q7")) == "/trips/s/", "trailing slash kept")
        #expect(path(Self.link("https://x.example/trips/s", "wd:Q7")) == "/trips/s", "no slash added")
    }

    // MARK: Odd ids cannot inject parameters

    @Test func anIDWithAnAmpersandCannotAddAParameter() {
        let id = "a&ref=evil"
        let u = Self.link("https://x.example/p", id)
        #expect(Self.items(u).filter { $0.name == "ref" }.map(\.value) == ["roampass"], "exactly one ref, and it is ours")
        #expect(Self.items(u).filter { $0.name == "pid" }.map(\.value) == [id], "pid is the whole id")
        #expect(Self.items(u).count == 2)
        let hand = Self.rawPairs(u)
        #expect(hand.map(\.0) == ["ref", "pid"] && hand.map(\.1) == ["roampass", id], "a naive parser sees the same: \(hand)")
    }

    @Test(arguments: ["a b", "x=y", "#frag", "100%", "50%25", "a+b", "a?b", "é/ü", "wd:Q1;rm", "a\nb", "tab\there", "😀", "a&b&c=d", "ref=evil&pid=evil", "&", "=", "%", "%%", " ", "../x", "\\", "\"quote\"", "<tag>"])
    func oddIDsRoundTripAndStayOneValue(_ id: String) {
        let u = Self.link("https://x.example/p?k=v", id)
        #expect(u.scheme == "https" && u.host == "x.example" && u.path == "/p")
        #expect(Self.items(u).map(\.name) == ["k", "ref", "pid"], "\(id.debugDescription): no extra keys in \(u)")
        #expect(Self.items(u).last?.value == id, "\(id.debugDescription) round-trips")
        let hand = Self.rawPairs(u)
        #expect(hand.map(\.0) == ["k", "ref", "pid"] && hand.last?.1 == id, "hand-split: \(hand)")
        #expect(u.fragment == nil, "'#' in the id must not start a fragment: \(u)")
        // The raw pid value has no unescaped separator characters.
        let raw = URLComponents(url: u, resolvingAgainstBaseURL: false)?.percentEncodedQuery ?? ""
        let rawPid = String(raw.split(separator: "&", omittingEmptySubsequences: false).last?.dropFirst("pid=".count) ?? "")
        for bad in ["&", "=", "#", "+", " ", "?"] { #expect(!rawPid.contains(bad), "raw pid '\(rawPid)' contains '\(bad)'") }
    }

    @Test func anEmptyIDStillGivesAWellFormedLink() {
        let u = Self.link("https://x.example/p", "")
        #expect(u.scheme == "https" && Self.pairs(u).map(\.0) == ["ref", "pid"] && Self.items(u).first { $0.name == "ref" }?.value == "roampass")
        #expect((Self.items(u).first { $0.name == "pid" }?.value ?? "") == "")
    }

    // MARK: Purity

    @Test func theLinkIsPureAndTheStoredURLIsUntouched() {
        let s = Self.story("https://x.example/p?a=1#f")
        let before = s.url
        let a = s.linkURL(forPlaceID: "wd:Q7"), b = s.linkURL(forPlaceID: "wd:Q7")
        #expect(a == b && a.absoluteString == b.absoluteString)
        #expect(s.url == before && s.url.absoluteString == "https://x.example/p?a=1#f", "Story.url stays the plain URL")
        #expect(s.linkURL(forPlaceID: "wd:Q8") != a, "another id, another link")
        // Applying it to an already linked URL does not stack: the second link replaces the pair.
        let twice = Story(title: "T", author: nil, url: a, lang: nil).linkURL(forPlaceID: "wd:Q9")
        #expect(Self.pairs(twice).map(\.0) == ["a", "ref", "pid"] && Self.items(twice).last?.value == "wd:Q9")
    }

    @Test func theLinkOfARealLookingStoryIsTheDocumentedExample() {
        let u = Self.link("https://everymilestory.com/trips/schwyz-a-quiet-town-at-the-heart-of-switzerland/", "wd:Q68155")
        #expect(u.host == "everymilestory.com" && URLComponents(url: u, resolvingAgainstBaseURL: false)?.path == "/trips/schwyz-a-quiet-town-at-the-heart-of-switzerland/")
        #expect(Self.items(u) == [URLQueryItem(name: "ref", value: "roampass"), URLQueryItem(name: "pid", value: "wd:Q68155")])
    }
}
