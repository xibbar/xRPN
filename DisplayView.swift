//
//  DisplayView.swift
//  xRPN
//
//  Created by 藤岡岳之 on 2022/01/27.
//

import SwiftUI

struct DisplayView: View {
    @EnvironmentObject private var calculator: CalculatorModel
    @Environment(\.editMode) private var editMode
    @ScaledMetric(relativeTo: .largeTitle) private var rowHeight: CGFloat = 58
    private let feedback = UINotificationFeedbackGenerator()

    private enum Bottom: Equatable {
        case input(String)
        case result(CalculatorModel.StackRow)
    }

    var body: some View {
        let rows = calculator.displayRows
        let showsInput = rows.isEmpty || !calculator.entry.isEmpty
        let bottom: Bottom = showsInput ? .input(calculator.entry)
            : rows.last.map(Bottom.result) ?? .input("")
        let height = CGFloat(rows.count + (showsInput ? 1 : 0)) * rowHeight

        GeometryReader { geometry in
            ScrollViewReader { proxy in
                List {
                    ForEach(rows) { row in
                        line(calculator.formattedNumber(row.value), color: Color("DisplayLetter"))
                            .accessibilityIdentifier(row.id == rows.last?.id ? "stack.top" : "stack.row")
                    }
                    .onMove(perform: calculator.moveRows)
                    .onDelete(perform: calculator.deleteRows)

                    if showsInput {
                        line(calculator.entry.isEmpty ? "0" : calculator.formattedEntry,
                             color: calculator.entry.isEmpty ? .blue : .orange)
                            .accessibilityIdentifier("entry")
                            .id("input")
                    }
                }
                .listStyle(.plain)
                .environment(\.defaultMinListRowHeight, rowHeight)
                .frame(height: min(height, geometry.size.height))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .contentShape(Rectangle())
                .onTapGesture(count: 2, perform: toggleEditMode)
                .task(id: bottom) {
                    guard editMode?.wrappedValue.isEditing != true else { return }
                    switch bottom {
                    case .input: proxy.scrollTo("input", anchor: .bottom)
                    case .result(let row): proxy.scrollTo(row.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func line(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.largeTitle)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .foregroundStyle(color)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
    }

    private func toggleEditMode() {
        guard let editMode else { return }
        if editMode.wrappedValue.isEditing {
            editMode.wrappedValue = .inactive
        } else {
            guard calculator.canCalculate else {
                feedback.notificationOccurred(.warning)
                return
            }
            guard calculator.commitEntry() else { return }
            editMode.wrappedValue = .active
        }
        feedback.notificationOccurred(.success)
    }
}

struct StackEditButton: View {
    @Environment(\.editMode) private var editMode
    @EnvironmentObject private var calculator: CalculatorModel
    private let feedback = UINotificationFeedbackGenerator()

    var body: some View {
        let editing = editMode?.wrappedValue.isEditing == true
        Button {
            guard calculator.commitEntry() else { return }
            editMode?.wrappedValue = editing ? .inactive : .active
            if calculator.stack.isEmpty { feedback.notificationOccurred(.warning) }
        } label: {
            Image(systemName: editing ? "checkmark" : "pencil")
        }
        .accessibilityLabel(editing ? "編集を終了" : "スタックを編集")
    }
}

struct DisplayViewPreviews: PreviewProvider {
    static var previews: some View { ContentView() }
}
