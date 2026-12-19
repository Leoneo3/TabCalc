import Foundation
@main struct Tests {
    static func main() async throws {
        for (seq,expected) in [("12+34=","46"),("4÷0=","錯誤"),("100+10%=","110"),("2×3−1=","5"),("1.2+0.3=","1.5"),("1⌫3±","-3"),("3+×2=","6")] {
            var c = Calculator()
            for k in seq { c.tap(String(k)) }
            precondition(c.display == expected,seq)
        }
        for group in groups {
            for a in group.items.indices {
                for b in group.items.indices {
                    precondition(abs(group.convert(group.convert(17,a,b),b,a)-17)<1e-8)
                }
            }
        }
        precondition(groups[3].convert(32,1,0)==0)
        precondition(groups[1].convert(100,0,1)==9.290304)
        var pad = PadState()
        for key in "128×5=" {
            pad.tap(String(key),on:.calculator)
            pad = try JSONDecoder().decode(PadState.self, from: JSONEncoder().encode(pad))
        }
        precondition(pad.calculator.display == "640")
        pad.tap("AC",on:.calculator)
        precondition(pad.calculator.display == "0")
        let quote = Quote(date:Date(),rates:["USD":1,"HKD":7.8])
        for key in "780" { pad.tap(String(key),on:.money) }
        precondition(pad.result(.money,quote:quote) == "100")
        precondition(pad.result(.money,quote:nil) == "—")
        pad.tap("swap",on:.money)
        precondition(pad.result(.money,quote:quote) == "6084")
        pad.tap("AC",on:.money)
        for _ in 0..<3 { pad.tap("group",on:.unit) }
        for key in "40" { pad.tap(String(key),on:.unit) }
        pad.tap("±",on:.unit)
        precondition(pad.result(.unit,quote:nil) == "-40")
        for _ in groups {
            for _ in 0..<20 {
                pad.tap("target",on:.unit)
                pad.tap("source",on:.unit)
                precondition(pad.source != pad.target)
                _ = pad.result(.unit,quote:nil)
            }
            pad.tap("group",on:.unit)
        }
        print("Calculator, conversions and widget state OK")
        if CommandLine.arguments.contains("--live") {
            let q = try await Quote.load()
            print(q.rates.count, q.rate("USD","HKD") as Any)
            precondition(Quote.cached?.rates == q.rates)
        }
    }
}
