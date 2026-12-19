import SwiftUI
import AppKit
import WidgetKit

@main class Delegate: NSObject, NSApplicationDelegate, ObservableObject {
    static func main() {
        let app = NSApplication.shared
        let delegate = Delegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
    @Published var tab = 0
    @Published var opened = 0
    let panel = NSWindow(contentRect:NSRect(x:0,y:0,width:340,height:436),
                         styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
    lazy var item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.image = NSImage(systemSymbolName:"plus.forwardslash.minus",accessibilityDescription:"TabCalc")
        item.button?.target = self
        item.button?.action = #selector(toggle)
        let bar = NSMenu()
        func submenu(_ title:String, _ entries:[(String,Selector,String)]) {
            let item = bar.addItem(withTitle:title, action:nil,keyEquivalent:"")
            let menu = NSMenu(title:title)
            for (label,action,key) in entries {
                menu.addItem(withTitle:label,action:action,keyEquivalent:key)
            }
            item.submenu = menu
        }
        submenu("TabCalc",[("隱藏 TabCalc",#selector(NSApplication.hide(_:)),"h"),
                           ("結束 TabCalc",#selector(NSApplication.terminate(_:)),"q")])
        submenu("編輯",[("還原",Selector(("undo:")),"z"),("剪下",#selector(NSText.cut(_:)),"x"),
                        ("複製",#selector(NSText.copy(_:)),"c"),("貼上",#selector(NSText.paste(_:)),"v"),
                        ("全選",#selector(NSText.selectAll(_:)),"a")])
        submenu("視窗",[("關閉視窗",#selector(NSWindow.performClose(_:)),"w"),
                        ("縮到最小",#selector(NSWindow.performMiniaturize(_:)),"m")])
        NSApp.mainMenu = bar
        panel.title = "TabCalc"
        panel.isReleasedWhenClosed = false
        panel.appearance = NSAppearance(named:.darkAqua)
        panel.collectionBehavior = [.moveToActiveSpace]
        panel.contentViewController = NSHostingController(rootView:Content(model:self))
        panel.center()
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        if UserDefaults.standard.string(forKey: "lastWidgetBuild") != build {
            WidgetCenter.shared.reloadAllTimelines()
            UserDefaults.standard.set(build, forKey: "lastWidgetBuild")
        }
        show()
    }
    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows:Bool) -> Bool { show(); return true }
    func application(_ application:NSApplication, open urls:[URL]) {
        guard let url = urls.first, url.host == "open", let i = Int(url.lastPathComponent), (0...2).contains(i) else { return }
        tab = i
        show()
    }
    @objc func toggle() { if panel.isKeyWindow && panel.isVisible { panel.performClose(nil) } else { show() } }
    func show() {
        guard panel.contentViewController != nil else { return }
        opened += 1
        NSApp.activate(ignoringOtherApps:true)
        if panel.isMiniaturized { panel.deminiaturize(nil) }
        if let screen = panel.screen ?? NSScreen.main {
            panel.setFrame(panel.constrainFrameRect(panel.frame,to:screen),display:true)
        }
        panel.makeKeyAndOrderFront(nil)
    }
}
let mint = Color(red:0.38,green:0.91,blue:0.76)
struct Content: View {
    @ObservedObject var model: Delegate
    @State private var calc = Calculator()
    @State private var category = 0
    @State private var from = [0,0]; @State private var to = [1,1]
    @State private var input = ["1","100"]
    @State private var quote = Quote.cached
    @State private var failed = false; @State private var busy = false; @State private var copied = false
    @FocusState private var editing: Bool
    var idx: Int { model.tab == 2 ? 1 : 0 }
    var fx: Bool { idx == 1 }
    var units: [String] { fx ? currencies : groups[category].items.map { $0.0 } }
    var a: Int { from[idx] }
    var b: Int { to[idx] }
    var value: String {
        if model.tab == 0 { return calc.display }
        guard let x = Double(input[idx].trimmingCharacters(in:.whitespacesAndNewlines)), x.isFinite else { return "—" }
        if fx {
            guard let r = quote?.rate(units[a],units[b]) else { return "—" }
            return fmt(x*r)
        }
        return fmt(groups[category].convert(x,a,b))
    }
    func refresh() {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            do { quote = try await Quote.load(); failed = false } catch { failed = true }
            busy = false
        }
    }
    func focus() {
        editing = model.tab != 0
        if fx { refresh() }
    }
    var body: some View {
        VStack(spacing:14) {
            HStack(spacing:4) {
                ForEach(0..<3) { i in
                    Button { model.tab = i } label: {
                        Text(["計數機","單位轉換","貨幣兌換"][i]).fontWeight(.semibold).frame(maxWidth:.infinity).frame(height:32)
                            .background(model.tab == i ? mint : Color.clear,in:Capsule()).foregroundStyle(model.tab == i ? Color.black : Color.white)
                            .contentShape(Rectangle())
                    }.keyboardShortcut(KeyEquivalent(Character(String(i+1))),modifiers:.command)
                }
            }.padding(3).background(.black.opacity(0.24),in:Capsule())
            if model.tab == 0 { keypad } else { conversion.frame(maxHeight:.infinity) }
        }.padding(18).frame(width:340,height:436,alignment:.top)
        .buttonStyle(.plain).preferredColorScheme(.dark).foregroundStyle(.white)
        .background(LinearGradient(colors:[Color(red:0.09,green:0.2,blue:0.23),Color(red:0.08,green:0.09,blue:0.14)],startPoint:.topLeading,endPoint:.bottom))
        .onAppear { focus() }.onChange(of:model.tab) { focus() }.onChange(of:model.opened) { focus() }
        .onReceive(Timer.publish(every:60,on:.main,in:.common).autoconnect()) { _ in if fx && model.panel.isVisible { refresh() } }
    }
    var result: some View {
        HStack {
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(value,forType:.string)
                copied = true
                DispatchQueue.main.asyncAfter(deadline:.now()+1) { copied = false }
            } label: { Image(systemName:copied ? "checkmark" : "doc.on.doc").foregroundStyle(mint) }.help("複製結果").disabled(value == "—" || value == "錯誤")
            Spacer()
            Text(value).font(.system(size:39,weight:.medium,design:.rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.38)
        }.frame(height:52)
    }
    var keypad: some View {
        VStack(spacing:8) {
            HStack { Text(calc.op).foregroundStyle(mint); Spacer(); Button { calc.tap("⌫") } label: { Image(systemName:"delete.left") } }
            result
            ForEach(["AC ± % ÷","7 8 9 ×","4 5 6 −","1 2 3 +","0 . ="],id:\.self) { row in
                HStack(spacing:8) {
                    ForEach(row.components(separatedBy:" "),id:\.self) { key in
                        let special = "÷×−+=".contains(key)
                        Button { calc.tap(key) } label: {
                            Text(key).font(.system(size:21,weight:.medium,design:.rounded))
                                .frame(width:key == "0" ? 148 : 70,height:44)
                                .foregroundStyle(key == "=" ? Color.black : special ? mint : .white)
                                .background(key == "=" ? mint : special ? mint.opacity(0.14) : .white.opacity(row.hasPrefix("AC") ? 0.17 : 0.08),in:RoundedRectangle(cornerRadius:14))
                                .contentShape(Rectangle())
                        }
                    }
                }
            }
        }.focusable().focusEffectDisabled().onKeyPress { event in
            let s = event.characters
            if let k = ["-":"−","*":"×","/":"÷","\r":"=","\u{7f}":"⌫","c":"AC"].first(where:{$0.key == s})?.value { calc.tap(k); return .handled }
            if s.count == 1 && "0123456789.+%=".contains(s) { calc.tap(s); return .handled }
            return .ignored
        }
    }
    func menu(_ selection: Binding<Int>) -> some View {
        Picker("",selection:selection) {
            ForEach(Array(units.enumerated()),id:\.offset) { i, label in Text(label).tag(i) }
        }.labelsHidden().frame(width:124).id("\(model.tab)-\(category)")
    }
    var conversion: some View {
        VStack(spacing:16) {
            if !fx {
                Picker("類別",selection:Binding(get:{category},set:{from[0]=0;to[0]=1;category=$0})) {
                    ForEach(groups.indices,id:\.self) { i in Text(groups[i].name).tag(i) }
                }
            }
            HStack {
                menu($from[idx])
                Spacer()
                Button { let old = a; from[idx] = b; to[idx] = old } label: { Image(systemName:"arrow.left.arrow.right").foregroundStyle(mint) }.help("對調")
                Spacer()
                menu($to[idx])
            }
            TextField("輸入數值",text:$input[idx]).focused($editing).textFieldStyle(.plain).font(.title).multilineTextAlignment(.trailing).padding(12).background(.black.opacity(0.22),in:RoundedRectangle(cornerRadius:12))
            HStack { Text("換算結果"); Spacer(); Text(units[b]).foregroundStyle(mint) }.font(.caption)
            result
            if fx {
                Divider()
                HStack {
                    VStack(alignment:.leading,spacing:4) {
                        Text("Coinbase  ·  參考匯率")
                        if let date = quote?.date {
                            Text((failed ? "離線快取 " : "取得於 ") + date.formatted(date:.abbreviated,time:.shortened))
                        } else { Text(busy ? "正在取得報價…" : "未取得報價，請重試") }
                    }.font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button { refresh() } label: { Label(busy ? "更新中" : "更新",systemImage:"arrow.clockwise").foregroundStyle(mint) }.disabled(busy)
                }
            }
        }
    }
}
