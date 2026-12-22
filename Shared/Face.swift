import SwiftUI
import WidgetKit

enum Library {
    static let group = "group.com.rookiei1.mintwidget"
    static func location(_ index: Int) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("card-\(index).json")
    }
    static func read(_ index: Int) -> Card {
        if let url = location(index), let raw = try? String(contentsOf: url, encoding: .utf8), let card = try? Card.parse(raw) { return card }
        return Card.examples[index]
    }
    static func write(_ card: Card, to index: Int) throws {
        guard let url = location(index) else { throw Card.Issue("共享空间不可用，请检查 App Groups 签名") }
        try card.code.write(to: url, atomically: true, encoding: .utf8)
        guard read(index).code == card.code else { throw Card.Issue("保存校验失败") }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
extension Card {
    var backdrop: LinearGradient {
        let palette = (colors ?? ["#102B36","#197364"]).map { hex -> Color in
            let v = Int(hex.dropFirst(),radix:16) ?? 0
            return Color(red: Double(v >> 16)/255, green: Double(v >> 8 & 255)/255, blue: Double(v & 255)/255)
        }
        return LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
struct Face: View {
    let card: Card
    let date: Date
    var body: some View {
        let (main,sub,p) = card.display(date)
        GeometryReader { proxy in
            let wide = proxy.size.width > 230
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: card.symbol ?? "sparkles")
                    Text(card.title).minimumScaleFactor(0.6).lineLimit(1)
                    Spacer(minLength: 0)
                }.font(.system(size: 14,weight: .semibold))
                Spacer(minLength: 2)
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(main).font(.system(size: wide ? 34 : 27, weight:.bold,design:.rounded)).lineLimit(2).minimumScaleFactor(0.42)
                        if !sub.isEmpty {
                            Text(sub).font(.caption).lineLimit(2).minimumScaleFactor(0.68).opacity(0.9)
                        }
                    }
                    Spacer(minLength: 0)
                    if card.layout == "ring", let p {
                        ZStack {
                            Circle().stroke(.white.opacity(0.21),lineWidth: 5)
                            Circle().trim(from: 0,to: CGFloat(p)).stroke(.white,style: StrokeStyle(lineWidth: 5,lineCap: .round)).rotationEffect(.degrees(-90))
                        }.frame(width: wide ? 72 : 37,height: wide ? 72 : 37).padding(3)
                    }
                }
                if card.layout == "chart", let bars = card.bars {
                    HStack(alignment:.bottom,spacing:4) {
                        ForEach(bars.indices,id:\.self) { i in
                            Capsule().fill(.white.opacity(i == bars.count-1 ? 1 : 0.54)).frame(height: max(2,CGFloat(bars[i])*31))
                        }
                    }.frame(height:32,alignment:.bottom)
                } else if card.layout != "ring", let p {
                    GeometryReader { g in
                        Capsule().fill(.white.opacity(0.22)).overlay(alignment:.leading) {
                            Capsule().frame(width:g.size.width*CGFloat(p))
                        }
                    }.frame(height:6).padding(.top,6)
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
        }.foregroundStyle(.white).shadow(color:.black.opacity(0.2),radius:2,y:1)
    }
}
