import Foundation

/// Keeps generic pictures of one kind from coming one after another in a list. A pure reordering step over an already ordered list:
/// it knows nothing about art, places or the catalog. The key of an item is the identity of the generic picture it resolves to;
/// nil (an own illustration or code-drawn art) never conflicts with anything, not even another nil.
enum ArtSpread {
    /// How far ahead of the head of the remaining list a different item is looked for.
    static let window = 8

    /// Greedy and deterministic: repeat while items remain: take the head of the remaining list; if its key is non-nil and equals the key of
    /// the item placed last (`after` for the first slot), look at the next `window` items and take the first one whose key differs, else keep
    /// the head. The result is a permutation of the input; an already fine list comes back unchanged and no item moves more than
    /// `window` positions later. `after` is the last key of the previous page.
    static func spread<T>(_ items: [T], after: String? = nil, key: (T) -> String?) -> [T] {
        guard items.count > 1 || after != nil else { return items }
        let keys = items.map(key)
        // `taken` marks placed items; `head` is the first index not yet placed. Each step looks at most `window` items ahead.
        var taken = [Bool](repeating: false, count: items.count)
        var out: [T] = []
        out.reserveCapacity(items.count)
        var last = after
        var head = 0
        while head < items.count {
            if taken[head] { head += 1; continue }
            var pick = head
            if let k = keys[head], k == last {
                var seen = 0, j = head + 1
                while j < items.count, seen < window {
                    if !taken[j] {
                        seen += 1
                        if keys[j] != k { pick = j; break }
                    }
                    j += 1
                }
            }
            taken[pick] = true
            out.append(items[pick])
            last = keys[pick]
            if pick == head { head += 1 }
        }
        return out
    }
}
