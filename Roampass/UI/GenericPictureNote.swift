import SwiftUI
import UIKit

/// The mail the "Send a request" button hands to the system (`mailto:`): the place name and id and an empty line the user can fill in. The
/// app makes no request and stores nothing; the address and the tone are those of the other mails (`SuggestPlaceMail`, `ReportErrorMail`).
enum PictureRequestMail {
    static let address = SuggestPlaceMail.address

    static func subject(placeName: String) -> String { "Roampass: picture for \(oneLine(placeName))" }

    static func body(placeName: String, placeID: String) -> String {
        "Place: \(oneLine(placeName))\nID: \(placeID)\n\nPlease add or redraw the picture of this place. What it looks like (optional):"
    }

    static func url(placeName: String, placeID: String) -> URL {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        func encode(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: allowed) ?? "" }
        return URL(string: "mailto:\(address)?subject=\(encode(subject(placeName: placeName)))&body=\(encode(body(placeName: placeName, placeID: placeID)))")
            ?? URL(string: "mailto:\(address)")!
    }

    private static func oneLine(_ s: String) -> String {
        s.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
    }
}

/// A small, quiet marker over the picture of a place that shows a stand-in illustration (nothing for a place with its own). Overlay only:
/// it takes no layout space. The visible capsule is 28 pt, the tap target 44 pt. Tapping it opens `GenericPictureSheet`.
struct GenericPictureIndicator: View {
    let place: Place
    @State private var showing = false

    var body: some View {
        if BundledPlaceArt.showsGenericPicture(place) {
            Button { showing = true } label: {
                Image(systemName: "paintbrush.pointed")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.ink)
                    .frame(width: 28, height: 28)
                    .background(Theme.cardScrim.opacity(0.78), in: Circle())
                    .overlay { Circle().strokeBorder(Theme.line, lineWidth: 0.7) }
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(2)
            .accessibilityLabel("Illustration is a close match, not this exact place")
            .accessibilityHint("Opens a note about the picture")
            .sheet(isPresented: $showing) {
                GenericPictureSheet(place: place).presentationDetents([.medium, .large]).presentationDragIndicator(.visible).appearanceChoice()
            }
        }
    }
}

/// The friendly note behind the indicator, with the offer to send a request by mail.
struct GenericPictureSheet: View {
    let place: Place
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var mailUnavailable = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "paintbrush.pointed").font(.system(size: 30, weight: .semibold)).foregroundStyle(Theme.accent)
                    .padding(.top, 20).accessibilityHidden(true)
                Text("A close match for now").font(Theme.rounded(.title2, weight: .bold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                Text("We don't have a picture of \(place.name) yet, so we picked the illustration that fits it best. If it doesn't look right, we would love to add it or redraw it.")
                    .font(Theme.rounded(.body)).foregroundStyle(Theme.ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text("Would you like to send us a request to add or fix the picture?")
                    .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.slate).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if mailUnavailable {
                    Text("There is no mail app set up on this device, so we copied our address and a short note. You can paste them into any mail app: \(PictureRequestMail.address)")
                        .font(.footnote).foregroundStyle(Theme.slate).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        .padding(12).background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityAddTraits(.updatesFrequently)
                }
                Button { send() } label: { Label("Send a request", systemImage: "envelope").placeAction(.primary) }
                    .accessibilityHint("Opens a mail you can edit before sending")
                    .padding(.top, 6)
                Button { dismiss() } label: { Text("Not now").placeAction(.secondary) }
            }
            .frame(maxWidth: .infinity).padding(.horizontal, ScreenTitle.horizontalPadding).padding(.bottom, 24)
        }
        .background(Theme.canvas)
    }

    private func send() {
        let url = PictureRequestMail.url(placeName: place.name, placeID: place.id)
        openURL(url) { accepted in
            guard !accepted else { return }
            UIPasteboard.general.string = "\(PictureRequestMail.address)\n\(PictureRequestMail.subject(placeName: place.name))\n\n\(PictureRequestMail.body(placeName: place.name, placeID: place.id))"
            mailUnavailable = true
        }
    }
}
