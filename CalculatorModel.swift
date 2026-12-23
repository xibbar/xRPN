import SwiftUI

/// 画面への状態通知と警告フィードバックを担当する。
@MainActor
final class CalculatorModel: ObservableObject {
    struct StackRow: Identifiable, Equatable {
        let id: UUID
        let value: Decimal
        var copyText: String { NSDecimalNumber(decimal: value).stringValue }
    }

    struct Calculation: Identifiable, Codable {
        private(set) var id = UUID()
        let left: Decimal
        let operation: RPNEngine.Operation
        let right: Decimal
        let result: Decimal
    }

    private struct Snapshot {
        let engine: RPNEngine
        let ids: [UUID]
        var history: [Calculation]
    }

    @Published private var previous: Snapshot?
    @Published private(set) var history: [Calculation] = []
    var canUndo: Bool { previous != nil }

    func undo() {
        guard let previous else { return }
        engine = previous.engine
        rowIDs = previous.ids
        history = previous.history
        self.previous = nil
        save()
    }

    func recall(_ result: Decimal) { send(.recall(result)) }
    func insertFactor(_ value: Decimal) { send(.factor(value)) }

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

    private struct SavedState: Codable {
        let engine: RPNEngine
        let history: [Calculation]
    }

    private let defaults: UserDefaults?
    private static let stateKey = "calculator.state.v1"
    @Published private(set) var fractionDigits = 7
    @Published private(set) var grouping = true
    @Published private(set) var haptics = true

    init(stack: [Decimal] = [], defaults: UserDefaults? = nil) {
        self.defaults = defaults
        let saved = defaults?.data(forKey: Self.stateKey).flatMap {
            try? PropertyListDecoder().decode(SavedState.self, from: $0)
        }
        let restored = saved?.engine ?? RPNEngine(stack: stack)
        engine = restored
        rowIDs = restored.stack.map { _ in UUID() }
        history = Array((saved?.history ?? []).prefix(100))
        fractionDigits = min(15, max(0, defaults?.object(forKey: "fractionDigits") as? Int ?? 7))
        grouping = defaults?.object(forKey: "grouping") as? Bool ?? true
        haptics = defaults?.object(forKey: "haptics") as? Bool ?? true
        formatter.maximumFractionDigits = fractionDigits
        formatter.usesGroupingSeparator = grouping
    }

    func configure(digits: Int, grouping: Bool, haptics: Bool) {
        fractionDigits = min(15, max(0, digits))
        self.grouping = grouping
        self.haptics = haptics
        formatter.maximumFractionDigits = fractionDigits
        formatter.usesGroupingSeparator = grouping
        defaults?.set(fractionDigits, forKey: "fractionDigits")
        defaults?.set(grouping, forKey: "grouping")
        defaults?.set(haptics, forKey: "haptics")
    }

    private func save() {
        guard let defaults else { return }
        let state = SavedState(engine: engine, history: history)
        do {
            defaults.set(try PropertyListEncoder().encode(state), forKey: Self.stateKey)
        } catch {
            assertionFailure("計算状態の保存に失敗しました: \(error)")
        }
    }

    func deleteHistory(id: UUID? = nil) {
        history.removeAll { id == nil || $0.id == id }
        // 計算の取り消しで削除済みの履歴が復活しないようにする。
        previous?.history.removeAll { id == nil || $0.id == id }
        save()
    }

    var entry: String { engine.entry }
    var stack: [Decimal] { engine.stack }
    var shouldReplaceEntry: Bool { engine.shouldReplaceEntry }

    @discardableResult
    private func send(_ action: RPNEngine.Action) -> Bool {
        do {
            let before = Snapshot(engine: engine, ids: rowIDs, history: history)
            try engine.apply(action)
            updateRowIDs(after: action)
            if case .calculate(let operation) = action, let result = stack.first {
                let old = before.engine
                let left = old.stack[old.entry.isEmpty ? 1 : 0]
                let right = old.entryValue ?? old.stack[0]
                history.insert(Calculation(left: left, operation: operation, right: right, result: result), at: 0)
                if history.count > 100 { history.removeLast() }
                previous = before
            } else if engine != before.engine || rowIDs != before.ids {
                previous = before
            }
            save()
            return true
        } catch {
            if haptics { feedbackGenerator.notificationOccurred(.warning) }
            return false
        }
    }

    var canCalculate: Bool { engine.canCalculate }

    func calculate(_ symbol: String) {
        guard let operation = RPNEngine.Operation(rawValue: symbol) else {
            if haptics { feedbackGenerator.notificationOccurred(.warning) }
            return
        }
        send(.calculate(operation))
    }

    func inputDigits(_ digits: String) { send(.inputDigits(digits)) }
    func toggleSign() { send(.toggleSign) }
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

    var entryCopyText: String { entry.isEmpty ? "0" : entry }

    var formattedEntry: String {
        guard !entry.isEmpty else { return "" }
        let integer = entry.prefix(while: { $0 != "." })
        let digits = integer.drop(while: { $0 == "0" || $0 == "-" })
        var display = digits.isEmpty ? "0" : ""
        let count = digits.count
        for (index, digit) in digits.enumerated() {
            if grouping && index > 0 && (count - index).isMultiple(of: 3) { display.append(",") }
            display.append(digit)
        }
        return (entry.hasPrefix("-") ? "-" : "") + display + entry[integer.endIndex...]
    }
}
