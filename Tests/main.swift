import Foundation
struct Case: Decodable { let valid: Bool; let input: String }
let cases = try JSONDecoder().decode([Case].self, from: Data(contentsOf: URL(fileURLWithPath:"Tests/cases.json")))
for item in cases {
    precondition(((try? Card.parse(item.input)) != nil) == item.valid, item.input)
}
for card in Card.examples {
    let parsed = try Card.parse("~~~json\n" + card.code + "\n~~~")
    precondition(parsed.code == card.code)
}
let d = Card.day("2028-02-28")!
let c = Card(title:"a",value:"b",mode:"countdown",target:"2028-03-01")
precondition(c.display(d).0 == "2 天")
precondition(c.display(Card.day("2028-03-01")!).0 == "就是今天")
precondition(c.display(Card.day("2028-03-02")!).0 == "已过 1 天")
precondition(Card.examples[0].display(Card.day("2028-01-01")!).2 == 0)
print("Passed \(cases.count) parsing cases, template round trips and date checks")
