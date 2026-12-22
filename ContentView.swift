//
//  ContentView.swift
//  xRPN
//
//  Created by fujioka on 2021/12/27.
//

import SwiftUI


struct ContentView: View {
    @StateObject private var calculator = CalculatorModel()

    @State private var showingHistory = false
    @State private var showingSettings = false

    var body: some View {
        VStack {
            HStack {
                Button { showingHistory = true } label: {
                    Label("履歴", systemImage: "clock.arrow.circlepath")
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("history")
                Spacer()
                Button { showingSettings = true } label: {
                    Image(systemName: "gearshape").frame(width: 44, height: 44)
                }
                .accessibilityLabel("設定")
                .accessibilityIdentifier("settings")
            }
            .padding(.horizontal)
            DisplayView()
            KeyboardView()
        }
        .sheet(isPresented: $showingHistory) { HistoryView(calculator: calculator) }
        .sheet(isPresented: $showingSettings) { FactorSettings() }
        .environmentObject(calculator)
    }
}

struct ContentViewPreviews: PreviewProvider {
    static var previews: some View {
        Group {
            ContentView()
                .previewDevice("iPhone 11")
        }
    }
}

private struct HistoryView: View {
    @ObservedObject var calculator: CalculatorModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Text("計算履歴").font(.headline)
                Spacer()
                Button("閉じる") { dismiss() }
            }.padding()
            if calculator.history.isEmpty {
                Spacer()
                Text("まだ計算履歴がありません").foregroundStyle(.secondary)
                Spacer()
            } else {
                Text("タップすると結果をスタックに積みます").font(.footnote)
                List(calculator.history) { item in
                    Button {
                        calculator.recall(item.result)
                        dismiss()
                    } label: {
                        VStack(alignment: .trailing) {
                            Text("\(item.left.description) \(item.operation.rawValue) \(item.right.description)")
                                .foregroundStyle(.secondary)
                            Text("= " + item.result.description).font(.title3)
                        }.frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .accessibilityIdentifier("history.result")
                }
            }
        }
    }
}

struct FactorSettings: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("taxPercent") private var tax = "10"
    @AppStorage("tsuboFactor") private var tsubo = "3.305"
    @State private var percent = ""
    @State private var factor = ""

    static func number(_ text: String) -> Decimal? {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        guard normalized.range(of: #"^[0-9]+([.][0-9]+)?$"#, options: .regularExpression) != nil,
              normalized.count <= 30 else { return nil }
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    var body: some View {
        VStack {
            HStack {
                Button("キャンセル") { dismiss() }
                Spacer()
                Text("設定").font(.headline)
                Spacer()
                Button("保存") {
                    guard let rate = Self.number(percent), let value = Self.number(factor), value > 0 else { return }
                    tax = rate.description
                    tsubo = value.description
                    dismiss()
                }.disabled(Self.number(percent) == nil || (Self.number(factor) ?? 0) <= 0)
            }.padding()
            Form {
                Section("消費税率（％）") {
                    TextField("10", text: $percent).accessibilityIdentifier("taxPercent")
                }
                Section("坪換算係数（1坪あたりの平方メートル）") {
                    TextField("3.305", text: $factor).accessibilityIdentifier("tsuboFactor")
                }
                Button("初期値に戻す") { percent = "10"; factor = "3.305" }
            }.keyboardType(.decimalPad)
        }.onAppear { percent = tax; factor = tsubo }
    }
}
