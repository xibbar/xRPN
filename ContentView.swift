//
//  ContentView.swift
//  xRPN
//
//  Created by fujioka on 2021/12/27.
//

import SwiftUI


struct ContentView: View {
    @StateObject private var calculator: CalculatorModel

    init(defaults: UserDefaults? = nil) {
        _calculator = StateObject(wrappedValue: CalculatorModel(defaults: defaults))
    }

    @State private var showingHelp = false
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
                Button { showingHelp = true } label: {
                    Image(systemName: "questionmark.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel("使い方")
                .accessibilityIdentifier("help")
                Button { showingSettings = true } label: {
                    Image(systemName: "gearshape").frame(width: 44, height: 44)
                }
                .accessibilityLabel("設定")
                .accessibilityIdentifier("settings")
            }
            .padding(.horizontal)
            if UIDevice.current.userInterfaceIdiom == .pad {
                GeometryReader { geometry in
                    tabletLayout(in: geometry.size)
                }
            } else {
                DisplayView()
                KeyboardView()
            }
        }
        .sheet(isPresented: $showingHistory) { HistoryView(calculator: calculator) }
        .sheet(isPresented: $showingHelp) { CalculatorHelp() }
        .sheet(isPresented: $showingSettings) { FactorSettings(calculator: calculator) }
        .environmentObject(calculator)
    }

    @ViewBuilder
    private func tabletLayout(in size: CGSize) -> some View {
        let horizontal = size.width >= 760 && size.width > size.height
        // Keep space for two visible rows and allow the keypad to shrink in narrow windows.
        let availableWidth = horizontal ? size.width * 0.55 : size.width
        let availableHeight = horizontal ? size.height : size.height - 116
        let side = max(1, min(108, floor((availableWidth - 48) / 5),
                              floor((availableHeight - 64) / 5)))
        let keypad = KeyboardView(keySize: side)
        if horizontal {
            HStack(alignment: .bottom, spacing: 16) {
                DisplayView()
                Divider()
                keypad
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        } else {
            VStack(spacing: 8) {
                DisplayView()
                keypad
            }
            .frame(maxWidth: max(360, side * 5 + 48))
            .frame(maxWidth: .infinity)
            .padding(.bottom, 8)
        }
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
    @State private var confirmingClear = false
    @ObservedObject var calculator: CalculatorModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Text("計算履歴").font(.headline)
                if !calculator.history.isEmpty {
                    Button("全削除", role: .destructive) { confirmingClear = true }
                        .confirmationDialog("計算履歴をすべて削除しますか？", isPresented: $confirmingClear, titleVisibility: .visible) {
                            Button("すべて削除", role: .destructive) { calculator.deleteHistory() }
                            Button("キャンセル", role: .cancel) {}
                        } message: {
                            Text("スタックと入力欄は残ります。履歴の削除は取り消せません。")
                        }
                }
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
                    .swipeActions {
                        Button("削除", role: .destructive) { calculator.deleteHistory(id: item.id) }
                    }
                }
            }
        }
    }
}

struct FactorSettings: View {
    @ObservedObject var calculator: CalculatorModel
    @State private var digits = 7
    @State private var grouping = true
    @State private var haptics = true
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
                    calculator.configure(digits: digits, grouping: grouping, haptics: haptics)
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
                Section("表示と操作") {
                    Stepper("小数点以下 最大\(digits)桁", value: $digits, in: 0...15)
                    Toggle("桁区切り", isOn: $grouping)
                    Toggle("コピー・警告時の振動", isOn: $haptics)
                }
                Button("初期値に戻す") {
                    percent = "10"
                    factor = "3.305"
                    digits = 7
                    grouping = true
                    haptics = true
                }
                DisclosureGroup("プライバシーポリシー") {
                    Text("privacy.body")
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("privacy.body")
                    Link("GitHub Issues", destination: URL(string: "https://github.com/xibbar/xRPN/issues")!)
                }
            }.keyboardType(.decimalPad)
        }.onAppear {
            percent = tax
            factor = tsubo
            digits = calculator.fractionDigits
            grouping = calculator.grouping
            haptics = calculator.haptics
        }
    }
}

private struct CalculatorHelp: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Text("使い方").font(.headline)
                Spacer()
                Button("閉じる") { dismiss() }
            }.padding()
            List {
                Section("まずは 10 − 3 を計算") {
                    Text("10 → 緑の矢印（ENTER）→ 3 → −").bold()
                    Text("答えは 7 です。数値を先に入力し、最後に演算キーを押します。")
                    Text("ENTER は数値を積み、入力欄にも残します。次の数字で新しい入力が始まります。5 → ENTER → × なら 25 です。")
                }
                Section("スタックと入力欄") {
                    Text("下側がスタックの先頭です。オレンジは入力中の数値です。± は符号を反転し、左右の矢印は上位2つの値を交換します。")
                    Text("数値をタップすると表示用に丸める前の値をコピーできます。確定した行は長押しして上下に移動、左スワイプで削除できます。")
                    Text("⌫ は1文字削除。▼ は入力を消し、入力がなければ先頭を削除します。AC は入力とスタックを消します。戻る矢印で直前の1操作を取り消せます。")
                }
                Section("坪と税") {
                    Text("坪と税は設定した係数を入力します。10 → 坪 → × で平方メートルに、100 → 税 → × で税込額に換算します。逆の換算には ÷ を使います。")
                }
                Section("保存と履歴") {
                    Text("入力、スタック、直近100件の計算履歴は端末に保存されます。履歴の式をタップすると結果を再利用できます。左スワイプで1件、全削除で全件を消せます。履歴の削除は取り消せません。")
                }
            }
        }
    }
}
