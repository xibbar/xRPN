import SwiftUI

/// 画面への状態通知と警告フィードバックを担当する。
@MainActor
final class RPNData: ObservableObject {
    @Published private var engine: RPNEngine
    private let generator = UINotificationFeedbackGenerator()

    init(stack: [Decimal] = []) {
        engine = RPNEngine(stack: stack)
    }

    var enterringString: String { engine.entry }
    var stackNumbers: [Decimal] { engine.stack }
    var newEnterring: Bool { engine.replaceOnDigit }

    @discardableResult
    private func send(_ action: RPNEngine.Action) -> Bool {
        do {
            try engine.apply(action)
            return true
        } catch {
            generator.notificationOccurred(.warning)
            return false
        }
    }

    func fourOperatable() -> Bool { engine.canCalculate }

    func fourOperate(_ symbol: String) {
        guard let operation = RPNEngine.Operation(rawValue: symbol) else {
            generator.notificationOccurred(.warning)
            return
        }
        send(.calculate(operation))
    }

    func number(_ digits: String) { send(.digits(digits)) }
    func enter() { send(.enter) }
    func dot() { send(.dot) }
    func allClear() { send(.clear) }
    func drop() { send(.drop) }
    func deleteLeft() { send(.deleteLeft) }
    func xy_trade() { send(.swap) }
    func tax() { send(.tax) }
    func tsubo() { send(.tsubo) }
    func commitEntry() -> Bool { send(.commit) }
    func move(_ indices: IndexSet, to destination: Int) { send(.move(indices, to: destination)) }
    func remove(_ indices: IndexSet) { send(.remove(indices)) }

    func enterringStringWithDelimiter() -> String {
        guard !enterringString.isEmpty else { return "" }
        let integer = enterringString.prefix(while: { $0 != "." })
        let digits = integer.drop(while: { $0 == "0" })
        var display = digits.isEmpty ? "0" : ""
        let count = digits.count
        for (index, digit) in digits.enumerated() {
            if index > 0 && (count - index).isMultiple(of: 3) { display.append(",") }
            display.append(digit)
        }
        return display + enterringString[integer.endIndex...]
    }
}
