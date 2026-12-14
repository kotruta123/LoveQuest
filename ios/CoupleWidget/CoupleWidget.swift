import WidgetKit
import SwiftUI

struct PairMoment: TimelineEntry {
    let date: Date
    var text = "Time for two"
}
struct PairProvider: TimelineProvider {
    func placeholder(in context: Context) -> PairMoment { PairMoment(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (PairMoment) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PairMoment>) -> Void) {
        let data = UserDefaults(suiteName: "group.app.hugshuffle.couples")
        let detail = data?.string(forKey: "widgetDetail") ?? "Time for two"
        completion(Timeline(entries: [PairMoment(date: Date(), text: detail)], policy: .never))
    }
}
@main struct CoupleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CoupleWidget", provider: PairProvider()) { moment in
            VStack(alignment: .leading, spacing: 8) {
                Label("HugShuffle", systemImage: "heart.fill").foregroundColor(.pink).bold()
                Text(moment.text).lineLimit(4).privacySensitive()
            }.padding().modifier(CardBackground())
        }.configurationDisplayName("HugShuffle").description("A small reminder for the two of you.")
    }
}
struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { Color.pink.opacity(0.10) }
        } else {
            content.background(Color.pink.opacity(0.10))
        }
    }
}
