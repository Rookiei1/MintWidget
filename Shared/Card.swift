import Foundation

struct Card: Codable {
    let title, value: String
    var note: String?
    var mode: String?
    var target: String?
    var progress: Double?
    var colors: [String]?
    var symbol: String?
    var layout: String?
    var bars: [Double]?

    static let examples = [
        Card(title: "时间胶囊", value: "今年已走过", mode: "year", colors: ["#143A39","#187663"], symbol: "hourglass", layout: "ring"),
        Card(title: "海边计划", value: "距离出发", mode: "countdown", target: stamp(Calendar.current.date(byAdding: .day, value: 30, to: Date())!), colors: ["#232553","#6460CF"], symbol: "airplane"),
        Card(title: "本周阅读", value: "186 分钟", note: "每天读一点", colors: ["#632A27","#C05C36"], symbol: "book.fill", layout: "chart", bars: [0.3,0.6,0.45,0.9,0.42,0.72,1])
    ]
    static var calendar: Calendar { Calendar(identifier: .gregorian) }
    static func stamp(_ date: Date) -> String {
        let c = calendar.dateComponents([.year,.month,.day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func day(_ s: String) -> Date? {
        let parts = s.split(separator: "-").compactMap { Int($0) }
        guard s.utf8.count == 10, parts.count == 3, (1...9999).contains(parts[0]),
              (1...12).contains(parts[1]), (1...31).contains(parts[2]),
              let d = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
              stamp(d) == s else { return nil }
        return d
    }
    struct Issue: LocalizedError {
        let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }
    static func parse(_ raw: String) throws -> Card {
        guard raw.utf8.count <= 16384 else { throw Issue("代码超过 16 KB，请精简内容") }
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("~~~") || s.hasPrefix(String(repeating: "\u{60}", count: 3)) {
            s = s.components(separatedBy: "\n").dropFirst().dropLast().joined(separator: "\n")
        }
        let data = Data(s.utf8)
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String:Any] else { throw Issue("请粘贴一个完整的 JSON 对象，检查双引号和逗号") }
        let keys = ["title","value","note","mode","target","progress","colors","symbol","layout","bars"]
        for (k,v) in obj {
            guard keys.contains(k), !(v is NSNull) else { throw Issue("请移除未知或空字段 \(k.prefix(24))") }
        }
        guard let c = try? JSONDecoder().decode(Card.self, from: data) else { throw Issue("需要 title 和 value 两个字符串，请检查各字段类型") }
        for (v,n) in [(c.title,20),(c.value,32),(c.note ?? "—",48),(c.symbol ?? "a",64)] {
            guard !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, v.count <= n else { throw Issue("文字不能为空，标题限 20 字，主文限 32 字，备注限 48 字") }
        }
        guard ["text","date","year","countdown"].contains(c.mode ?? "text"),
              ["plain","ring","chart"].contains(c.layout ?? "plain") else { throw Issue("请检查 mode 或 layout 的取值") }
        if c.mode == "countdown", day(c.target ?? "") == nil { throw Issue("倒计时需要有效日期，如 2028-06-01") }
        if let p = c.progress, !(0...1).contains(p) { throw Issue("progress 应在 0 到 1 之间") }
        if c.layout == "ring", c.progress == nil, c.mode != "year" { throw Issue("圆环需要 progress 或 year 模式") }
        if let a = c.colors, a.count != 2 || !a.allSatisfy({ $0.range(of: "^#[0-9A-Fa-f]{6}$", options: .regularExpression) != nil && $0.count == 7 }) { throw Issue("colors 需要两个 #RRGGBB 色值") }
        if c.layout == "chart" || c.bars != nil {
            guard let a = c.bars, (2...14).contains(a.count), a.allSatisfy({ (0...1).contains($0) }) else { throw Issue("bars 需要 2 至 14 个 0 到 1 的数字") }
        }
        return c
    }
    var code: String {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]
        return String(decoding: (try? e.encode(self)) ?? Data(), as: UTF8.self)
    }
    func display(_ now: Date) -> (String,String,Double?) {
        let cal = Self.calendar
        switch mode {
        case "year":
            let span = cal.dateInterval(of: .year, for: now)!
            let p = now.timeIntervalSince(span.start) / span.duration
            return (String(format: "%.1f%%",p*100), value, p)
        case "date":
            return (now.formatted(.dateTime.locale(Locale(identifier:"zh_CN")).month().day().weekday()),value,progress)
        case "countdown":
            if let end = Self.day(target ?? "") {
                let n = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: end).day ?? 0
                return (n == 0 ? "就是今天" : n > 0 ? "\(n) 天" : "已过 \(-n) 天", value, progress)
            }
            fallthrough
        default: return (value,note ?? "",progress)
        }
    }
}
