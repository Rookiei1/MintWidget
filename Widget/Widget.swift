import SwiftUI
import AppIntents
import WidgetKit

enum Slot: String, AppEnum {
    case first, second, third
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "卡片位置"
    static var caseDisplayRepresentations: [Slot: DisplayRepresentation] = [.first:"卡片 1", .second:"卡片 2", .third:"卡片 3"]
    var index: Int { self == .first ? 0 : self == .second ? 1 : 2 }
}
struct ChooseCard: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "选择言片"
    @Parameter(title: "卡片", default: .first) var slot: Slot
}
struct Entry: TimelineEntry {
    let date: Date
    let card: Card
    let index: Int
}
struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(),card: Card.examples[0],index:0) }
    func snapshot(for configuration: ChooseCard, in context: Context) async -> Entry {
        let i = configuration.slot.index
        return Entry(date: Date(),card: Library.read(i),index:i)
    }
    func timeline(for configuration: ChooseCard, in context: Context) async -> Timeline<Entry> {
        let e = await snapshot(for: configuration,in:context)
        let cal = Card.calendar
        let tomorrow = cal.date(byAdding:.day,value:1,to:cal.startOfDay(for:e.date))!
        var items = [e]
        if e.card.mode == "year" {
            var d = e.date.addingTimeInterval(3600)
            while d < tomorrow {
                items.append(Entry(date:d,card:e.card,index:e.index))
                d = d.addingTimeInterval(3600)
            }
        }
        items.append(Entry(date:tomorrow,card:e.card,index:e.index))
        return Timeline(entries:items,policy:.after(tomorrow))
    }
}
@main struct MintWidgetExtension: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind:"MintCard", intent: ChooseCard.self, provider: Provider()) { e in
            Face(card:e.card,date:e.date)
                .containerBackground(for:.widget) { e.card.backdrop.overlay(Color.black.opacity(0.16)) }
                .widgetURL(URL(string:"mintwidget://card/\(e.index)"))
        }
        .configurationDisplayName("言片")
        .description("长按编辑小组件，切换已保存的卡片。")
        .supportedFamilies([.systemSmall,.systemMedium])
    }
}
