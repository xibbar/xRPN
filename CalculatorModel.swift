import SwiftUI

/// 画面への状態通知と警告フィードバックを担当する。
@MainActor
final class CalculatorModel: ObservableObject {
    struct StackRow: Identifiable, Equatable {
        let id: UUID
        let value: Decimal
    }

    @Published private var engine: RPNEngine
    // 表示順のID。値が同じ行でも移動・削除時に区別する。
    private var rowIDs: [UUID]
    private let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.maximumFractionDigits = 7
        return formatter
    }()
    private let feedbackGenerator = UINotificationFeedbackGenerator()

    init(stack: [Decimal] = []) {
        engine = RPNEngine(stack: stack)
        rowIDs = stack.map { _ in UUID() }
    }

    var entry: String { engine.entry }
    var stack: [Decimal] { engine.stack }
    var shouldReplaceEntry: Bool { engine.shouldReplaceEntry }

    @discardableResult
    private func send(_ action: RPNEngine.Action) -> Bool {
        do {
            try engine.apply(action)
            updateRowIDs(after: action)
            return true
        } catch {
            feedbackGenerator.notificationOccurred(.warning)
            return false
        }
    }

    var canCalculate: Bool { engine.canCalculate }

    func calculate(_ symbol: String) {
        guard let operation = RPNEngine.Operation(rawValue: symbol) else {
            feedbackGenerator.notificationOccurred(.warning)
            return
        }
        send(.calculate(operation))
    }

    func inputDigits(_ digits: String) { send(.inputDigits(digits)) }
    func enter() { send(.enter) }
    func inputDecimalPoint() { send(.inputDecimalPoint) }
    func clearAll() { send(.clearAll) }
    func drop() { send(.drop) }
    func deleteLastCharacter() { send(.deleteLastCharacter) }
    func swapXY() { send(.swapXY) }
    func insertTaxFactor() { send(.insertTaxFactor) }
    func insertTsuboFactor() { send(.insertTsuboFactor) }
    func commitEntry() -> Bool { send(.commitEntry) }
    var displayRows: [StackRow] {
        zip(rowIDs, stack.reversed()).map { StackRow(id: $0, value: $1) }
    }

    func formattedNumber(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        return formatter.string(from: number) ?? number.stringValue
    }

    // 行番号は 0...n-1、挿入位置は 0...n なので、反転式が異なる。
    private func stackIndices(_ rows: IndexSet) -> IndexSet? {
        let count = stack.count
        guard rows.allSatisfy(stack.indices.contains) else { return nil }
        return IndexSet(rows.map { count - 1 - $0 })
    }

    func moveRows(from rows: IndexSet, to destination: Int) {
        guard let indices = stackIndices(rows), (0...stack.count).contains(destination) else { return }
        send(.move(indices, to: stack.count - destination))
    }

    func deleteRow(id: UUID) {
        guard let index = rowIDs.firstIndex(of: id) else { return }
        deleteRows(at: IndexSet(integer: index))
    }

    func deleteRows(at rows: IndexSet) {
        guard let indices = stackIndices(rows) else { return }
        send(.remove(indices))
    }

    private func updateRowIDs(after action: RPNEngine.Action) {
        let count = rowIDs.count
        switch action {
        case .move(let indices, let destination):
            let rows = IndexSet(indices.map { count - 1 - $0 })
            rowIDs.move(fromOffsets: rows, toOffset: count - destination)
        case .remove(let indices):
            for index in indices { rowIDs.remove(at: count - 1 - index) }
        default:
            // 通常のキー操作で増減するのは表示の末尾だけ。
            if count > stack.count { rowIDs.removeLast(count - stack.count) }
            while rowIDs.count < stack.count { rowIDs.append(UUID()) }
            if case .swapXY = action {
                rowIDs.swapAt(stack.count - 1, stack.count - 2)
            }
        }
    }

    var formattedEntry: String {
        guard !entry.isEmpty else { return "" }
        let integer = entry.prefix(while: { $0 != "." })
        let digits = integer.drop(while: { $0 == "0" })
        var display = digits.isEmpty ? "0" : ""
        let count = digits.count
        for (index, digit) in digits.enumerated() {
            if index > 0 && (count - index).isMultiple(of: 3) { display.append(",") }
            display.append(digit)
        }
        return display + entry[integer.endIndex...]
    }
}
