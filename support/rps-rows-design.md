# Place page: the four Roampass ratings (design)

Scope: one `SectionCard` on the place page, 1 to 4 rows, no new feature. Checked against `docs/art-style.md`: only existing tokens, own code-drawn art, no green / red / coral / orange / amber, no logos.

## 1. Layout

**Section.** `SectionCard(title: "Roampass rating")`, same look as Location / Facts: title ABOVE the card (`Theme.rounded(.subheadline, weight: .bold)`, `slate`, header trait), card `surface`, radius `ScreenMetrics.cardRadius`, padding `cardPadding` / `cardVerticalPadding`, 8 pt title gap, 16 pt between sections. A header is kept (once, not per row): without it "Worldwide 8.6" has no stated meaning. Row titles do NOT repeat the word "rating" (no duplicate labels). No subtitle, no caption, no scale legend ("of 10" lives only in the VoiceOver label). With 0 rows the whole `SectionCard` is not built (no title, no empty card).

**Position.** In the page's VStack right after `dateCard` (or after the action buttons when not visited) and BEFORE `locationCard`: header, buttons, date, **rating**, Location, Film locations, Travel story, About, Facts, Contact, Notes, Report error, Sources.

**Row.** `HStack(spacing: 12)`, minimum height 44 pt, rows separated by a 1 pt `line` hairline inset to the title (like Travel story rows); card inner spacing 0 between rows.
- Icon slot: 28 x 28 (`@ScaledMetric(relativeTo: .body)`, glyph drawn at 24 inside it), centred.
- Title: `Theme.rounded(.body)`, `ink`, up to 2 lines, `fixedSize(horizontal: false, vertical: true)`, leading.
- Number at the trailing edge: `Theme.rounded(.title3, weight: .bold).monospacedDigit()`, `accent`, always one decimal ("8.6", "10.0"), `lineLimit(1)`, `minimumScaleFactor(1)` (never shrinks; the column is wide enough).

**Bar: dropped.** Four thin 0..10 bars under four numbers is exactly the fitness-ring look and adds nothing: the number is the score, rows are comparable by reading four digits, and bars would double the visual weight of a quiet card. Numbers only.

**Dynamic Type.** Up to xxxLarge: one line as above, title wraps to 2 lines, number stays right, icon slot scales with `@ScaledMetric` (cap 40). At accessibility sizes (`dynamicTypeSize.isAccessibilitySize`): the row becomes a VStack(alignment: .leading, spacing 4): first line `HStack { icon; Spacer(); number }`, second line the title, full width, any number of lines. Row padding 10 pt top and bottom there.

**Light / dark.** Only adaptive tokens: `surface`, `ink`, `accent`, `ocean`, `line`, group colour (all have light and dark values). No fixed colours, no shadows. Contrast: `accent` on `surface` is 5.1:1 light / 8+ dark; group colours are the documented text colours.

## 2. Icons (24 pt, own artwork)

Style = `WaterfallGlyph` / `CaveGlyph` in `SymbolIcon.swift`: round caps and joins, stroke `0.085 * s`, one flat colour per shape, no gradients, no text. Each glyph additionally fills its closed area with its own colour at 16% (the medal "16% tint" language), so they read as small enamel pieces, not wireframes. All three are `Shape`s on `rect` (unit coordinates mapped to `min(w,h)`), used via `.stroke` plus `.fill`.

```swift
struct GlobeMark: Shape {          // colour: Theme.accent
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height)
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.addEllipse(in: CGRect(x: r.minX + 0.08 * s, y: r.minY + 0.08 * s, width: 0.84 * s, height: 0.84 * s))   // sphere
        p.addEllipse(in: CGRect(x: r.minX + 0.33 * s, y: r.minY + 0.08 * s, width: 0.34 * s, height: 0.84 * s))   // meridian
        p.move(to: pt(0.08, 0.50)); p.addLine(to: pt(0.92, 0.50))                                                  // equator
        return p
    }
}
struct FlagMark: Shape {           // colour: Theme.ocean
    func path(in r: CGRect) -> Path {
        let s = min(r.width, r.height)
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.move(to: pt(0.20, 0.08)); p.addLine(to: pt(0.20, 0.92))                                                  // pole
        p.move(to: pt(0.20, 0.14))                                                                                 // waving cloth
        p.addCurve(to: pt(0.86, 0.14), control1: pt(0.40, 0.04), control2: pt(0.66, 0.24))
        p.addLine(to: pt(0.86, 0.56))
        p.addCurve(to: pt(0.20, 0.56), control1: pt(0.66, 0.66), control2: pt(0.40, 0.46))
        p.closeSubpath()
        return p
    }
}
```

Drawing rules: `GlobeMark().fill(c.opacity(0.16))` under `GlobeMark().stroke(c, style: StrokeStyle(lineWidth: 0.085 * s, lineCap: .round, lineJoin: .round))`; the flag fills the cloth only (the pole is an open subpath, so the fill touches just the closed cloth). Frame `s` = 24 pt, centred in the 28 pt slot. The globe is deliberately a plain sphere with one meridian and the equator (no continents: no outline reuse, no `globe.europe.africa`, which already means UNESCO and continents).

1. **Worldwide**: `GlobeMark`, `Theme.accent`.
2. **In its country**: `FlagMark`, `Theme.ocean` (a neutral own pennant, not the country's flag emoji: the title already names the country, and emoji would be a second, louder visual).
3. **In its group**: the EXISTING group icon: `SymbolIcon(group.symbol)` (so waterfalls and caves use their own glyphs), `.font(.system(size: 24, weight: .semibold))`, `.foregroundStyle(Theme.color(for: group))`. Nothing is redrawn.
4. **Country + group**: composition in the 28 pt slot: `FlagMark` at 0.70 scale anchored top-left (colour `ocean`), group `SymbolIcon` at 0.62 scale anchored bottom-right (group colour), with a knock-out halo behind the group symbol: a `Theme.surface` circle of 0.70 diameter centred at (0.70, 0.70) so the two overlap cleanly (the card is `surface` in both appearances). Below 14 pt the group glyph stays readable because it keeps the semibold SF weight; if a group icon is tiny-hostile, keep the same recipe, never swap in another colour.

States: rows are static information, so there is NO selected state and NO dim state (an unknown score removes the row; nothing is greyed out). Under Increase Contrast / Differentiate Without Color nothing changes: meaning is carried by the title text, never by colour. Reduce Motion: no animation exists.

Art-style check: own code-drawn shapes (provenance "code-drawn art"); tokens only; palette is blue / teal / group families; no flags of real countries, no emblem, no UNESCO mark, no red, coral, orange, amber or green; flat, no gradient, no noisy outline; reads at 24 pt like the existing glyphs.

## 3. Texts and accessibility

Titles come from Core as strings: `Worldwide`, the country name (`Germany`), the group title (`Waterfalls`), and `Germany · Waterfalls` (middle dot with spaces, the same separator as multi-country lines). The view adds no text of its own except the section title `Roampass rating`.

Each row: `.accessibilityElement(children: .ignore)`, label `"<title> rating 8.6 of 10"` (`"Worldwide rating 8.6 of 10"`, `"Germany · Waterfalls rating 8.6 of 10"`; the number spoken with one decimal), no hint, no traits (not a button). The icon is decorative: `.accessibilityHidden(true)` (also implied by `.ignore`). The section title keeps the header trait (from `SectionCard`).

## 4. Mock

```
 Roampass rating                               <- subheadline bold, slate, above the card
┌───────────────────────────────────────────┐
│ (globe)  Worldwide                    8.6 │  <- accent bold monospaced digits
│          ─────────────────────────────────│  <- line hairline
│ (flag)   Germany                      9.1 │
│          ─────────────────────────────────│
│ (fall)   Waterfalls                   8.4 │  <- group icon in its group colour
│          ─────────────────────────────────│
│ (flag+f) Germany · Waterfalls         9.3 │
└───────────────────────────────────────────┘

 Roampass rating
┌───────────────────────────────────────────┐
│ (flag)   Germany                      9.1 │  <- only known scores, same row, same card
└───────────────────────────────────────────┘

Accessibility size (one row):
┌─────────────────────────┐
│ (globe)              8.6│
│ Worldwide               │
└─────────────────────────┘
```
