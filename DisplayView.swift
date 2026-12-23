//
//  DisplayView.swift
//  xRPN
//
//  Created by 藤岡岳之 on 2022/01/27.
//

import SwiftUI
import UIKit

struct DisplayView: View {
    @EnvironmentObject private var calculator: CalculatorModel
    @ScaledMetric(relativeTo: .largeTitle) private var rowHeight: CGFloat = 58

    @State private var copyNotice: UUID?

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
                            .onTapGesture { copy(row.copyText) }
                            .accessibilityIdentifier(row.id == rows.last?.id ? "stack.top" : "stack.row")
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button("削除", role: .destructive) {
                                    calculator.deleteRow(id: row.id)
                                }
                            }
                    }
                    .onMove(perform: calculator.moveRows)

                    if showsInput {
                        line(calculator.entry.isEmpty ? "0" : calculator.formattedEntry,
                             color: calculator.entry.isEmpty ? Color("EmptyEntry") : Color("ActiveEntry"))
                            .onTapGesture { copy(calculator.entryCopyText) }
                            .accessibilityIdentifier("entry")
                            .id("input")
                    }
                }
                .listStyle(.plain)
                .environment(\.defaultMinListRowHeight, rowHeight)
                .frame(height: min(height, geometry.size.height))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .task(id: bottom) {
                    switch bottom {
                    case .input: proxy.scrollTo("input", anchor: .bottom)
                    case .result(let row): proxy.scrollTo(row.id, anchor: .bottom)
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            if copyNotice != nil {
                Text("コピーしました")
                    .font(.subheadline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("copy.notice")
            }
        }
        .task(id: copyNotice) {
            guard copyNotice != nil else { return }
            do {
                try await Task.sleep(nanoseconds: 1_500_000_000)
                copyNotice = nil
            } catch { return }
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        if calculator.haptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        copyNotice = UUID()
        UIAccessibility.post(notification: .announcement, argument: String(localized: "コピーしました"))
    }

    private func line(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.largeTitle)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .foregroundStyle(color)
            .contentShape(Rectangle())
            .accessibilityHint("タップしてコピー")
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
    }
}

struct DisplayViewPreviews: PreviewProvider {
    static var previews: some View { ContentView() }
}
