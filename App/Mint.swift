import SwiftUI
import FoundationModels

@main struct Mint: App {
    var body: some Scene { WindowGroup { Studio() } }
}

struct Studio: View {
    @State private var index = 0
    @State private var drafts = (0..<3).map { Library.read($0).code }
    @State private var wide = false
    @State private var prompt = ""
    @State private var busy = false
    @State private var notice: String?
    @State private var help = false
    @FocusState private var editing: Bool
    private var instructions: String {
        """
        你是言片小组件设计师。只输出一个 JSON 对象，不要解释、代码围栏或 null。必填 title (1-20 字标题) 和 value (1-32 字正文)。可选字段：symbol 为 SF Symbols 名，colors 为两个深色 #RRGGBB 的数组，文字固定白色。mode 取 text(默认)、date(当前日期)、year(年度进度)、countdown(需 target 为 yyyy-MM-dd)。动态模式会将 value 用作副标题。text 可加 note 备注最多48字。layout 可选 plain(默认)、ring(圆环必须提供 progress 或使用 year)、chart(须提供 bars，2-14个0到1的数)。progress 为0到1的数。禁止其他字段。今天是 \(Card.stamp(Date()))。不支持联网或实时外部数据。
        需求：\(prompt.isEmpty ? "设计一张极简的年度进度卡" : prompt)
        """
    }
    private var canGenerate: Bool {
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        return false
    }
    private func generate() {
        guard #available(iOS 26.0, *), canGenerate else { return }
        busy = true
        let n = index, question = instructions
        Task { @MainActor in
            defer { busy = false }
            do {
                let reply = try await LanguageModelSession().respond(to: question)
                drafts[n] = try Card.parse(reply.content).code
                editing = false
            } catch { notice = "生成失败，可复制提示词交给其他 AI。\n" + error.localizedDescription }
        }
    }
    private var preview: some View {
        let result = Result { try Card.parse(drafts[index]) }
        return VStack(spacing:16) {
            Picker("卡片",selection:$index) {
                ForEach(0..<3) { i in Text("卡片 \(i+1)").tag(i) }
            }.pickerStyle(.segmented)
            switch result {
            case .success(let card):
                TimelineView(.everyMinute) { time in
                    Face(card:card,date:time.date).padding(16)
                        .frame(width:wide ? 318 : 158,height:158)
                        .background(card.backdrop.overlay(Color.black.opacity(0.16)))
                        .clipShape(RoundedRectangle(cornerRadius:24,style:.continuous))
                        .shadow(color:.black.opacity(0.13),radius:12,y:7)
                }
            case .failure(let error):
                Label(error.localizedDescription,systemImage:"exclamationmark.circle").foregroundStyle(.orange).frame(height:158)
            }
            Button { wide.toggle() } label: {
                Label(wide ? "预览小号" : "预览中号",systemImage:"rectangle.2.swap").font(.caption.bold())
            }
        }
    }
    private var composer: some View {
        VStack(alignment:.leading,spacing:12) {
            Label("让 AI 设计",systemImage:"sparkles").font(.headline)
            TextField("例如：做一张去大理的紫色倒计时",text:$prompt,axis:.vertical)
                .lineLimit(1...4).focused($editing).textFieldStyle(.roundedBorder)
            HStack {
                if canGenerate {
                    Button(busy ? "生成中…" : "本机生成") { generate() }.buttonStyle(.borderedProminent)
                }
                Button("复制 AI 提示词") {
                    UIPasteboard.general.string = instructions
                    notice = "已复制。发给 ChatGPT、Claude 或 DeepSeek，再把回复粘贴到下方。"
                }.buttonStyle(.bordered)
            }
            if !canGenerate {
                Text("本机模型暂不可用。把提示词发给常用的 AI，再粘贴回复。").font(.caption).foregroundStyle(.secondary)
            }
        }.panel()
    }
    private var editor: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Text("组件代码").font(.headline)
                Spacer()
                PasteButton(payloadType:String.self) { values in
                    if let raw = values.first { drafts[index] = raw; editing = false }
                }.labelStyle(.titleAndIcon)
            }
            TextEditor(text:$drafts[index]).font(.system(.footnote,design:.monospaced))
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .focused($editing).frame(height:186).scrollContentBackground(.hidden)
                .padding(6).background(Color(.systemBackground),in:RoundedRectangle(cornerRadius:12))
            HStack {
                Menu("套用模板") {
                    ForEach(Card.examples.indices,id:\.self) { i in
                        Button(Card.examples[i].title) { drafts[index] = Card.examples[i].code }
                    }
                }
                Spacer()
                Button("还原") { drafts[index] = Library.read(index).code }
                Button("复制代码") { UIPasteboard.general.string = drafts[index]; notice = "代码已复制" }
            }.font(.subheadline)
        }.panel()
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:18) { preview; composer; editor }.padding()
            }.scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("言片").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.topBarTrailing) { Button("添加教程") { help = true } }
                ToolbarItemGroup(placement:.keyboard) { Spacer(); Button("完成") { editing = false } }
            }
            .safeAreaInset(edge:.bottom) {
                if !editing {
                    Button {
                        do {
                            let card = try Card.parse(drafts[index])
                            try Library.write(card,to:index)
                            drafts[index] = card.code
                            help = true
                        } catch { notice = error.localizedDescription }
                    } label: {
                        Label("保存到卡片 \(index+1)",systemImage:"square.and.arrow.down").frame(maxWidth:.infinity)
                    }.buttonStyle(.borderedProminent).controlSize(.large).padding().background(.thinMaterial)
                }
            }
            .disabled(busy)
            .alert("言片",isPresented:Binding(get:{notice != nil},set:{ if !$0 {notice = nil} })) {
                Button("知道了") { notice = nil }
            } message: { Text(notice ?? "") }
            .sheet(isPresented:$help) {
                VStack(alignment:.leading,spacing:18) {
                    Text("把卡片 \(index+1) 放到桌面").font(.title2.bold())
                    Text("1   保存后，长按主屏幕空白处，点「编辑」或左上角 ＋。")
                    Text("2   选择「添加小组件」，搜索「言片」，选小号或中号。")
                    Text("3   长按已添加的言片，点「编辑小组件」，选「卡片 \(index+1)」。")
                    Text("已添加的卡片会请求系统刷新。点桌面卡片可回到这里。").font(.footnote).foregroundStyle(.secondary)
                    Button("知道了") { help = false }.buttonStyle(.borderedProminent)
                }.padding(24).presentationDetents([.medium,.large])
            }
            .onOpenURL { url in
                if url.scheme == "mintwidget", url.host == "card", let i = Int(url.lastPathComponent), drafts.indices.contains(i) { index = i }
            }
        }.tint(Color(red:0.06,green:0.54,blue:0.43))
    }
}
extension View {
    func panel() -> some View {
        padding().background(Color(.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:20))
    }
}
