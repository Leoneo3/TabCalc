import SwiftUI
import WidgetKit
struct Entry: TimelineEntry {
    let date = Date()
    let q: Quote?
    var offline = false
}
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(q:nil) }
    func getSnapshot(in context: Context, completion: @escaping (Entry)->Void) { completion(Entry(q:Quote.cached)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>)->Void) {
        Task {
            let q = try? await Quote.load()
            completion(Timeline(entries:[Entry(q:q ?? Quote.cached,offline:q == nil)],policy:.after(Date().addingTimeInterval(1800))))
        }
    }
}
struct TabWidget: Widget {
    let kind = "TabCalcRates"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider:Provider()) { entry in
            VStack(spacing:10) {
                HStack {
                    Text("TabCalc").bold()
                    Spacer()
                    if let q = entry.q {
                        Text(entry.offline ? "上次取得" : "取得於")
                        Text(q.date, style:.time)
                    } else { Text("港幣參考匯率") }
                }.font(.caption)
                HStack {
                    ForEach(["USD","CNY","JPY"],id:\.self) { code in
                        VStack(alignment:.leading) {
                            Text((code == "JPY" ? "100 " : "1 ")+code).font(.caption).opacity(0.8)
                            Text(entry.q?.rate(code,"HKD").map { String(format:"$%.4f",$0 * (code == "JPY" ? 100 : 1)) } ?? "—").font(.headline).monospacedDigit()
                        }.frame(maxWidth:.infinity,alignment:.leading)
                    }
                }
                HStack {
                    ForEach(["計數機","單位","匯率"].indices,id:\.self) { i in
                        Link(destination:URL(string:"tabcalcmac://open/\(i)")!) {
                            Text(["計數機","單位","匯率"][i]).font(.callout.bold()).frame(maxWidth:.infinity).padding(.vertical,7).background(.white.opacity(0.16),in:Capsule())
                        }
                    }
                }
            }.foregroundStyle(.white).containerBackground(for:.widget) {
                LinearGradient(colors:[Color(red:0.08,green:0.35,blue:0.34),Color(red:0.09,green:0.13,blue:0.21)],startPoint:.topLeading,endPoint:.bottomTrailing)
            }
        }.configurationDisplayName("TabCalc 隨手計").description("查看港幣匯率，快速開啟計數機、單位或貨幣換算。").supportedFamilies([.systemMedium])
    }
}

import AppIntents

// The intent runs in the extension, with the same defaults as the timeline.
actor PadStore {
    static let shared = PadStore()
    static func read(_ pad: Pad) -> PadState {
        guard let data = UserDefaults.standard.data(forKey:pad.rawValue),
              let state = try? JSONDecoder().decode(PadState.self,from:data) else { return PadState() }
        return state
    }
    func press(_ pad: Pad, _ key: String) throws {
        var state = Self.read(pad)
        state.tap(key,on:pad)
        UserDefaults.standard.set(try JSONEncoder().encode(state),forKey:pad.rawValue)
    }
}

struct PressKey: AppIntent {
    static var title: LocalizedStringResource = "按鍵"
    static var isDiscoverable: Bool { false }
    static var openAppWhenRun: Bool { false }
    @Parameter(title:"按鍵") var key: String
    @Parameter(title:"小工具") var kind: String
    init() {}
    init(_ pad: Pad, _ value: String) { self.kind = pad.rawValue; self.key = value }
    func perform() async throws -> some IntentResult {
        guard let pad = Pad(rawValue:kind) else { return .result() }
        if pad == .money && key == "refresh" {
            _ = try? await Quote.load()
        } else {
            try await PadStore.shared.press(pad,key)
        }
        return .result()
    }
}

struct PadEntry: TimelineEntry {
    let date = Date()
    var state = PadState()
    var quote: Quote?
    var stale = false
}
struct PadProvider: TimelineProvider {
    let pad: Pad
    func placeholder(in context: Context) -> PadEntry { PadEntry() }
    func getSnapshot(in context: Context, completion: @escaping (PadEntry)->Void) {
        completion(PadEntry(state:PadStore.read(pad),quote:Quote.cached))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PadEntry>)->Void) {
        guard pad == .money else {
            completion(Timeline(entries:[PadEntry(state:PadStore.read(pad))],policy:.never))
            return
        }
        Task {
            var quote = Quote.cached
            var stale = false
            let last = UserDefaults.standard.double(forKey:"lastAttempt")
            if Date().timeIntervalSince(quote?.date ?? .distantPast) >= 1800 {
                if Date().timeIntervalSince1970 - last > 120 {
                    UserDefaults.standard.set(Date().timeIntervalSince1970,forKey:"lastAttempt")
                    if let new = try? await Quote.load() { quote = new }
                    else { stale = true }
                } else { stale = true }
            }
            let next = stale ? Date().addingTimeInterval(300) : (quote?.date ?? Date()).addingTimeInterval(1800)
            completion(Timeline(entries:[PadEntry(state:PadStore.read(pad),quote:quote,stale:stale)],policy:.after(next)))
        }
    }
}

private let sea = Color(red:0.4,green:0.93,blue:0.78)
// Keep each button's immutable intent across WidgetKit's layout passes.
// Performers still read the latest value in PadStore for every press.
@MainActor private enum KeyActions {
    static let calculatorRows = [["AC","±","%","÷"],["7","8","9","×"],["4","5","6","−"],["1","2","3","+"]]
    static let converterRows = [["1","2","3","4","5","⌫","AC"],["6","7","8","9","0",".","±"]]
    static let calculator = actions(.calculator,calculatorRows.flatMap { $0 } + ["0",".","=","⌫"])
    static let unit = actions(.unit,converterRows.flatMap { $0 } + ["group","source","swap","target"])
    static let money = actions(.money,converterRows.flatMap { $0 } + ["refresh","source","swap","target"])
    private static func actions(_ pad: Pad, _ names: [String]) -> [String:PressKey] {
        Dictionary(uniqueKeysWithValues:names.map { ($0,PressKey(pad,$0)) })
    }
    static func intent(_ pad: Pad, _ name: String) -> PressKey {
        let keys = pad == .calculator ? calculator : pad == .unit ? unit : money
        return keys[name] ?? PressKey(pad,name)
    }
}

struct PadView: View {
    let pad: Pad
    let entry: PadEntry
    var state: PadState { entry.state }
    var calc: Calculator { state.calculator }
    var body: some View {
        Group {
            if pad == .calculator { keypad } else { converter }
        }.font(.system(size:pad == .calculator ? 19 : 14,weight:.semibold,design:.rounded))
        .foregroundStyle(.white).buttonStyle(.plain)
        .containerBackground(for:.widget) {
            LinearGradient(colors:[Color(red:0.08,green:0.24,blue:0.26),Color(red:0.075,green:0.09,blue:0.15)],startPoint:.topLeading,endPoint:.bottomTrailing)
        }
    }
    func key(_ action:String, _ label:String? = nil, accent:Bool = false) -> some View {
        let equal = action == "="
        return Button(intent:KeyActions.intent(pad,action)) {
            Text(verbatim:label ?? action)
                .lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(equal ? Color.black : accent ? sea : .white)
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .background(equal ? sea : accent ? sea.opacity(0.15) : Color.white.opacity(0.11),in:RoundedRectangle(cornerRadius:pad == .calculator ? 13 : 8))
                .contentShape(Rectangle())
        }
    }
    func number(_ text:String, size:CGFloat) -> some View {
        Text(verbatim:text).font(.system(size:size,weight:.medium,design:.rounded))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.45)
            .frame(maxWidth:.infinity,alignment:.trailing).privacySensitive()
            .contentTransition(.identity).animation(nil,value:text)
    }
    var keypad: some View {
        VStack(spacing:6) {
            HStack {
                Text("TabCalc").font(.headline).foregroundStyle(sea)
                Spacer()
                Text(calc.op.isEmpty ? "" : fmt(calc.lhs)+" "+calc.op).font(.body).lineLimit(1).privacySensitive()
                    .contentTransition(.identity).animation(nil,value:calc.op)
                key("⌫",accent:true).frame(width:43)
            }.frame(height:26)
            number(calc.display,size:34).frame(height:40)
            ForEach(KeyActions.calculatorRows,id:\.self) { row in
                HStack(spacing:6) {
                    ForEach(row,id:\.self) { k in key(k,accent:Int(k) == nil) }
                }
            }
            HStack(spacing:6) {
                key("0")
                HStack(spacing:6) { key("."); key("=",accent:true) }
            }
        }
    }
    var converter: some View {
        let options = state.options(pad)
        return VStack(spacing:5) {
            HStack(spacing:5) {
                if pad == .unit {
                    key("group",groups[state.category].name+" ›",accent:true).frame(width:60)
                } else {
                    Button(intent:KeyActions.intent(.money,"refresh")) {
                        HStack(spacing:3) {
                            Image(systemName:"arrow.clockwise")
                            if let q = entry.quote {
                                if entry.stale { Text("舊") }
                                Text(q.date,style:.time)
                            } else { Text("更新") }
                        }.font(.caption2).lineLimit(1).minimumScaleFactor(0.65).foregroundStyle(sea)
                    }.buttonStyle(.plain).frame(width:76)
                }
                key("source",options[state.source]+" ›")
                key("swap","⇄",accent:true).frame(width:34)
                key("target",options[state.target]+" ›")
            }.frame(height:27)
            HStack(spacing:6) {
                number(state.amount,size:20).frame(maxWidth:.infinity)
                Text("→").foregroundStyle(sea)
                number(state.result(pad,quote:entry.quote),size:21).frame(maxWidth:.infinity).foregroundStyle(sea)
            }.frame(height:27)
            ForEach(KeyActions.converterRows,id:\.self) { row in
                HStack(spacing:4) {
                    ForEach(row,id:\.self) { k in key(k,accent:Int(k) == nil) }
                }
            }
        }
    }
}

struct PadWidget {
    let pad: Pad
    let title: String
    let detail: String
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:pad.rawValue,provider:PadProvider(pad:pad)) { entry in
            PadView(pad:pad,entry:entry)
        }.configurationDisplayName(Text(title)).description(Text(detail))
         .supportedFamilies(pad == .calculator ? [.systemLarge] : [.systemMedium])
    }
}
struct CalculatorWidget: Widget {
    var body: some WidgetConfiguration { PadWidget(pad:.calculator,title:"計數機",detail:"直接按數字及運算鍵計算。").body }
}
struct MoneyWidget: Widget {
    var body: some WidgetConfiguration { PadWidget(pad:.money,title:"貨幣兌換",detail:"按貨幣切換，按 ⇄ 對調。左上角更新參考匯率。").body }
}
struct UnitWidget: Widget {
    var body: some WidgetConfiguration { PadWidget(pad:.unit,title:"單位轉換",detail:"按類別及單位切換，用數字鍵輸入數值。").body }
}
@main struct TabWidgets: WidgetBundle {
    var body: some Widget {
        CalculatorWidget()
        MoneyWidget()
        UnitWidget()
        TabWidget()
    }
}
