import Foundation
import SwiftUI
import WidgetKit

struct PairMoment: TimelineEntry {
    let date: Date
    let text: String
}

struct PairProvider: TimelineProvider {
    func placeholder(in context: Context) -> PairMoment {
        PairMoment(date: Date(), text: "Time for two")
    }

    private func currentMoment() -> PairMoment {
        let group = "group.app.hugshuffle.couples"
        // Default builds have no shared container. Never use a private
        // UserDefaults domain as a substitute for a missing entitlement.
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil,
              let text = UserDefaults(suiteName: group)?.string(forKey: "widgetDetail"),
              !text.isEmpty else {
            return PairMoment(date: Date(), text: "Time for two")
        }
        return PairMoment(date: Date(), text: text)
    }

    func getSnapshot(in context: Context, completion: @escaping (PairMoment) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : currentMoment())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PairMoment>) -> Void) {
        // Flutter refreshes this snapshot on open and save.
        completion(Timeline(entries: [currentMoment()], policy: .never))
    }
}

@main
struct CoupleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CoupleWidget", provider: PairProvider()) { moment in
            VStack(alignment: .leading, spacing: 8) {
                Label("HugShuffle", systemImage: "heart.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.pink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(moment.text)
                    .font(.body)
                    .lineLimit(4)
                    .minimumScaleFactor(0.8)
                    .privacySensitive()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .modifier(CardBackground())
        }
        .configurationDisplayName("HugShuffle")
        .description("A small reminder for the two of you.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) { Color.pink.opacity(0.10) }
        } else {
            content.padding().background(Color.pink.opacity(0.10))
        }
    }
}
