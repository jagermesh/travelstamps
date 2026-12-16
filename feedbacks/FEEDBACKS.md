# Tester feedback

One entry per piece of feedback, newest at the bottom. Screenshots and other illustrations go in `feedbacks/illustrations/` and are linked from the entry (`illustrations/<date>-<n>-<short-name>.png`). Status: `new`, `planned` (see BACKLOG.md), `declined`, `done`.

---

## 1. Locations vs attractions, badges, ticket links (2026-12-16)

- **From:** a TestFlight tester, sent through TestFlight screenshot feedback on 2026-12-16 5:22 AM (app version 1.0 (3), iPhone 14, iOS 27.2.1, America/New_York). Name and email are in App Store Connect > TestFlight > Feedback; deliberately not copied here. Original text, in English:

  > You might want to differentiate locations from attractions and organize by that. For example Washington DC is a location and Washington Monument, Smithsonian, White House,… are attractions in that location. Maybe different badges for locations vs attractions. Locations in where you will monetize the site. Set up referral links to buy tickets to attractions maybe.

- **Illustrations:**
  - [Explore, United States scope: Landmarks, Mountains and Iconic cities chips, Washington, D.C. as the first card](illustrations/2026-12-16-1-cities-landmarks-chips.png) (fresh screenshot, light mode; used in the reply)
  - [Explore screen with the filter chip row](illustrations/2026-12-16-1-filter-chips.jpg) (App Store screenshot 01-explore: shows the row cut at the edge, which is why it is easy to miss)
- **Status:** split in two (owner, 2026-12-16):
  - Part A, finding the filters: `planned` (small): make the category chips easier to notice (the row is long, about 13 chips, and "Landmarks" and "Iconic cities" are far apart; for example reorder or group them and keep the row visibly scrollable). Not started.
  - Part B, location > attractions hierarchy, badges per location, ticket links: `new`, owner decision needed (tracked in BACKLOG.md, Ideas).
- **Notes:**
  - Location > attractions hierarchy needs new catalog data (Wikidata "located in" links) and UI; Core and tests first; visits and iCloud schema do not change.
  - Badges per location ("all attractions in X") fit the existing ring and badge model.
  - Ticket referral or affiliate links conflict with AGENTS.md (no monetization beyond the tip jar, no accounts or analytics, outbound links only): owner decision needed.
  - Already in the app: filter chips split cities ("Iconic cities"; worldwide also "Capitals") from attractions ("Landmarks", "Historic sites", "Mountains", "Castles", "Lighthouses" and more); there is no chip called "Cities". The chip set depends on the scope: in the United States scope the row is National parks, State and regional, Nature reserves, Historic sites, Landmarks, Mountains, Iconic cities, Beaches, Ski resorts, Entertainment parks, Zoos and gardens, and more, and there is no Capitals chip. Missing: the link between a location and the attractions inside it, and rings or badges per location.
- **Reply sent (draft, 2026-12-16, English):**

  > Thank you so much for such a thoughtful first look, this is exactly the kind of feedback that helps!
  >
  > Good news on the first part: Roampass can already tell locations from attractions. On the Explore and Journey screens there is a row of filter chips under the search field. "Iconic cities" shows locations like Washington, D.C., while "Landmarks", "Historic sites" and others show attractions like the Washington Monument:
  >
  > ![Explore with the Landmarks, Mountains and Iconic cities chips](illustrations/2026-12-16-1-cities-landmarks-chips.png)
  >
  > The row scrolls sideways, so more chips are hidden past the edge. We can see that it is easy to miss, and we will make it more noticeable.
  >
  > What is not there yet is the link between the two: seeing the attractions inside a location, and earning badges for completing a location. We love that idea and will think about it carefully. We cannot promise anything yet, but it is on our list.
  >
  > We are very grateful for your time and for every idea you share. Please keep them coming!

---

## 2. Add my own places, notes about a visit, bucket list (2026-12-16)

- **From:** a TestFlight tester, submitted 2026-12-16 11:52 AM (app version 1.0 (3), iPad (6th generation), iOS 17.7.11, America/New_York, Wi-Fi, screen 1024 by 768 pt). Sender in App Store Connect > TestFlight > Feedback; name and email not copied here. Original text, in English:

  > So far I love being able to track where I've been! I didn't see a way to add somewhere I've been, to count for visiting the state, other than marking somewhere in iconic cities, landmarks, etc. For instance I visited Whitney, Texas. I'd like to note this as a place visited and maybe make a note of what I did there, where I stayed, etc to refer back to if I go there again. I'd also love a "bucket list" feature- add places to my personal "bucket list". As I scrolled through I saw places I've never heard about before and places I've been wanting to visit, so I'd like a place to save these and quickly refer to when planning my next trip!

- **Illustrations:** none.
- **Status:** three requests, all `new`, owner decisions needed (tracked in BACKLOG.md, Ideas):
  - A. Add a place that is not in the catalog (custom place, e.g. a small town) so it counts toward the state or country: `new`, needs an iCloud schema decision.
  - B. Notes about a visit (what I did, where I stayed): partly there already, see notes.
  - C. Bucket list / "want to go" list: `new`, already a Pro candidate in BACKLOG.md; needs an iCloud schema decision.
- **Notes:**
  - B: a visit already has a `note` field and the place page has a "Notes" card (a text editor, shown after the place is marked as visited). The tester probably did not find it, or only looked at the first screen of the place page. A discoverability question, no new data.
  - A: a custom place would be a new user-data record (name, coordinates, country/region, optional note), which needs a CloudKit schema addition (additive, but the schema is already in production, so it must be re-deployed by the owner) and rules for counting it in states, countries, continents, ranks and badges. Place ids are stable catalog ids today (`wd:Q...` or `tsp:<slug>`); a custom place needs its own id space (for example a UUID with a `user:` prefix) that can never collide with the catalog. Questions to decide: does it count in progress rings (it has no category) and in the rank; can the user pick its position from the map; how to avoid abuse or duplicates of catalog places.
  - C: a "want to go" flag per catalog place is a small additive record (place id, date added) plus a list screen and a heart or bookmark button on place cards. Also an additive schema change. Pro-candidate question is open (BACKLOG.md).
  - Nothing here conflicts with the privacy or monetization rules.
  - Device: the app is iPhone-only (target device family 1), so on this iPad it ran in iPhone compatibility mode (a phone-sized window, scaled). Layout remarks from this tester may come from that mode; native iPad support is an owner decision, not planned.
- **Reply (draft, 2026-12-16, English):**

  > Thank you so much, we are glad you enjoy tracking where you've been, and this is really useful feedback!
  >
  > Notes already exist: once you mark a place as visited, its page has a "Notes" card where you can write what you did, where you stayed, and anything else you want to remember. It sits below the facts, so it is easy to miss, and we will look at making it easier to find.
  >
  > For now Roampass comes with a catalog of more than 20,000 places worldwide, selected and ranked by how interesting they are, so you can start exploring right away. Adding places that are not in it, like Whitney, Texas, so that they count toward a state, and a bucket list for places you want to visit are both great ideas. We love them and are thinking carefully about how to do them well. We cannot promise anything yet, but both are on our list.
  >
  > We are very grateful for your time and for every idea you share. Please keep them coming!
