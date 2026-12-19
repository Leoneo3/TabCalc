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
@main struct TabWidget: Widget {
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
