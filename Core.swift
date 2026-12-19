import Foundation

struct Calculator: Codable {
    var display = "0", op = ""
    var lhs = 0.0
    var fresh = true
    mutating func tap(_ key: String) {
        if key == "AC" || display == "錯誤" { self = Calculator() }
        if "0123456789.".contains(key) {
            if fresh { display = "0"; fresh = false }
            if key == "." {
                if !display.contains(".") { display += "." }
            } else if display.count < 15 {
                display = display == "0" ? key : display + key
            }
            return
        }
        guard let x = Double(display) else { return }
        switch key {
        case "⌫":
            if !fresh && !display.contains("e") {
                display.removeLast()
                if Double(display) == nil { display = "0" }
            }
        case "±": display = fmt(-x); fresh = false
        case "%": display = fmt(x / 100 * (["+", "−"].contains(op) ? lhs : 1)); fresh = false
        case "+","−","×","÷","=":
            if !fresh || op.isEmpty {
                switch op {
                case "+": lhs += x
                case "−": lhs -= x
                case "×": lhs *= x
                case "÷": if x == 0 { self = Calculator(); display = "錯誤"; return }; lhs /= x
                default: lhs = x
                }
                display = fmt(lhs)
            }
            op = key == "=" ? "" : key
            fresh = true
        default: break
        }
    }
}
func fmt(_ x: Double) -> String {
    x.isFinite ? String(format: "%.12g", x == 0 ? 0 : x) : "錯誤"
}

struct Measure {
    let name: String
    let items: [(String, Double)]
    func convert(_ x: Double, _ a: Int, _ b: Int) -> Double {
        if name == "溫度" {
            let c = a == 0 ? x : a == 1 ? (x-32)*5/9 : x-273.15
            return b == 0 ? c : b == 1 ? c*9/5+32 : c+273.15
        }
        return x * items[a].1 / items[b].1
    }
}
let groups = [
    Measure(name:"長度", items:[("米 m",1),("呎 ft",0.3048),("吋 in",0.0254),("厘米 cm",0.01),("毫米 mm",0.001),("公里 km",1000),("英里 mi",1609.344)]),
    Measure(name:"面積", items:[("平方呎",0.09290304),("平方米",1),("公頃",10000),("英畝",4046.8564224)]),
    Measure(name:"重量", items:[("公斤 kg",1),("磅 lb",0.45359237),("克 g",0.001),("港斤",0.60478982),("安士 oz",0.028349523125)]),
    Measure(name:"溫度", items:[("攝氏 °C",1),("華氏 °F",1),("開爾文 K",1)]),
    Measure(name:"容量", items:[("公升 L",1),("毫升 mL",0.001),("美制加侖",3.785411784),("英制加侖",4.54609)]),
    Measure(name:"速度", items:[("公里／時",1),("英里／時",1.609344),("米／秒",3.6),("節",1.852)])
]
let currencies = "HKD USD CNY JPY TWD EUR GBP AUD CAD SGD KRW THB MYR NZD CHF INR IDR PHP VND AED".components(separatedBy:" ")
struct Quote: Codable {
    let date: Date
    let rates: [String:Double]
    func rate(_ a: String, _ b: String) -> Double? {
        guard let x = rates[a], let y = rates[b] else { return nil }
        return y/x
    }
    static var cached: Quote? {
        guard let data = UserDefaults.standard.data(forKey:"quote") else { return nil }
        return try? JSONDecoder().decode(Quote.self, from:data)
    }
    static func load() async throws -> Quote {
        let url = URL(string:"https://api.coinbase.com/v2/exchange-rates?currency=USD")!
        let (data,response) = try await URLSession.shared.data(for: URLRequest(url:url, cachePolicy:.reloadIgnoringLocalCacheData, timeoutInterval:12))
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let obj = try JSONSerialization.jsonObject(with:data) as? [String:Any],
              let payload = obj["data"] as? [String:Any], payload["currency"] as? String == "USD",
              let raw = payload["rates"] as? [String:String] else { throw URLError(.badServerResponse) }
        var rates = raw.compactMapValues { Double($0) }.filter { currencies.contains($0.key) && $0.value.isFinite && $0.value > 0 }
        rates["USD"] = 1
        guard rates["HKD"] != nil else { throw URLError(.cannotParseResponse) }
        let q = Quote(date:Date(),rates:rates)
        UserDefaults.standard.set(try JSONEncoder().encode(q),forKey:"quote")
        return q
    }
}

enum Pad: String, Codable {
    case calculator = "TabCalcKeypad"
    case money = "TabCalcMoney"
    case unit = "TabCalcUnit"
}

struct PadState: Codable {
    var calculator = Calculator()
    var category = 0
    var source = 0
    var target = 1
    var amount = "0"

    func options(_ pad: Pad) -> [String] {
        pad == .money ? currencies : groups[category].items.map { $0.0 }
    }
    mutating func tap(_ key: String, on pad: Pad) {
        if pad == .calculator {
            guard ["AC","±","%","÷","×","−","+","=","⌫","."].contains(key) || Int(key).map({ (0...9).contains($0) && key.count == 1 }) == true else { return }
            calculator.tap(key)
            return
        }
        let n = options(pad).count
        switch key {
        case "group" where pad == .unit:
            category = (category + 1) % groups.count
            source = 0
            target = 1
        case "source":
            repeat { source = (source + 1) % n } while source == target
        case "target":
            repeat { target = (target + 1) % n } while target == source
        case "swap": swap(&source, &target)
        case "AC": amount = "0"
        case "±": amount = amount.hasPrefix("-") ? String(amount.dropFirst()) : "-" + amount
        case "⌫":
            amount.removeLast()
            if amount.isEmpty || amount == "-" { amount = "0" }
        case ".":
            if !amount.contains(".") { amount += "." }
        default:
            guard key.count == 1, "0123456789".contains(key), amount.count < 12 else { return }
            if amount == "0" { amount = key }
            else if amount == "-0" { amount = "-" + key }
            else { amount += key }
        }
    }
    func result(_ pad: Pad, quote: Quote?) -> String {
        let x = Double(amount) ?? 0
        if pad == .unit { return String(format:"%.8g",groups[category].convert(x,source,target)) }
        guard let rate = quote?.rate(currencies[source],currencies[target]) else { return "—" }
        return String(format:"%.8g",x*rate)
    }
}
