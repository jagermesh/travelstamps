#if REVIEW_TOOLS
import SwiftUI

/// Developer-only reviewer mode (compile flag `REVIEW_TOOLS`): the flag button and sheet, the list glyph and the Settings row.

/// The "Flag for review" button on the place page and its sheet.
struct ReviewFlagButton: View {
    let place: Place
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @State private var showing = false
    private let flags = ReviewFlags.shared

    var body: some View {
        let flagged = flags.isFlagged(place, catalog: catalog)
        Button { showing = true } label: {
            Label(flagged ? "Flagged for review" : "Flag for review", systemImage: flagged ? "flag.fill" : "flag")
                .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.slate)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .trailing) {
            if flags.saveFailed { Text("Could not save").font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate) }
        }
        .sheet(isPresented: $showing) { ReviewFlagSheet(place: place, catalog: catalog, home: settings.homeCountry(in: catalog)) }
    }
}

private struct ReviewFlagSheet: View {
    let place: Place
    let catalog: Catalog
    let home: String
    @Environment(\.dismiss) private var dismiss
    @State private var reasons: Set<String> = []
    @State private var note = ""
    private let flags = ReviewFlags.shared

    private static let titles: [(String, String)] = [
        ("art", "Art (wrong or missing illustration)"), ("category", "Category (wrong group or subtype)"),
        ("region", "Region (wrong region or country)"), ("name", "Name"), ("duplicate", "Duplicate"),
        ("remove", "Remove (should not be in the catalog)"), ("other", "Other")]

    var body: some View {
        NavigationStack {
            Form {
                Section(place.name) {
                    ForEach(Self.titles, id: \.0) { id, title in
                        Toggle(title, isOn: Binding(get: { reasons.contains(id) },
                                                    set: { if $0 { reasons.insert(id) } else { reasons.remove(id) } }))
                    }
                }
                Section("Note") { TextField("One line", text: $note) }
                if flags.isFlagged(place, catalog: catalog) {
                    Section { Button("Clear flag", role: .destructive) { flags.clear(place: place, catalog: catalog); dismiss() } }
                }
            }
            .navigationTitle("Flag for review").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        flags.save(place: place, catalog: catalog, reasons: reasons, note: note, home: home)
                        dismiss()
                    }
                    .disabled(reasons.isEmpty)
                }
            }
            .onAppear {
                if let f = flags.flag(for: place, catalog: catalog) { reasons = Set(f.reasons); note = f.note }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// A small flag on the corner of a card whose place is flagged.
struct ReviewFlagGlyph: View {
    let place: Place
    let catalog: Catalog
    var body: some View {
        if ReviewFlags.shared.isFlagged(place, catalog: catalog) {
            Image(systemName: "flag.fill").font(.caption.weight(.bold)).foregroundStyle(Theme.ink)
                .padding(6).background(Theme.cardScrim.opacity(0.85), in: Circle())
                .padding(8).accessibilityLabel("Flagged for review")
        }
    }
}

/// The Settings rows: the count, the share sheet with the JSON, and "Clear all" with a confirmation.
struct ReviewFlagsSettingsSection: View {
    @State private var confirming = false
    @State private var exportURL: URL?
    private let flags = ReviewFlags.shared

    var body: some View {
        SectionCard(title: "Review flags") {
            LabeledContent("Flagged places", value: "\(flags.count)")
            if flags.saveFailed {
                Text("Could not save the flags file.").font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
            }
            if let url = exportURL, flags.count > 0 {
                ShareLink(item: url) { Label("Share file", systemImage: "square.and.arrow.up") }
            }
            Button("Clear all", role: .destructive) { confirming = true }.disabled(flags.count == 0)
                .confirmationDialog("Clear all review flags?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Clear all", role: .destructive) { flags.clearAll() }
                    Button("Cancel", role: .cancel) {}
                } message: { Text("This removes every flag from this device.") }
        }
        .task(id: flags.count) { exportURL = flags.count > 0 ? flags.exportURL() : nil }
    }
}
#endif
