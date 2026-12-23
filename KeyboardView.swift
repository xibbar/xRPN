//
//  KeyboardView.swift
//  xRPN
//
//  Created by fujioka on 2022/02/11.
//

import SwiftUI

struct KeyboardView: View {
    @EnvironmentObject private var calculator: CalculatorModel

    @AppStorage("taxPercent") private var tax = "10"
    @AppStorage("tsuboFactor") private var tsubo = "3.305"

    var body: some View {
        VStack {
            HStack {
                VStack {
                    SymbolKey(systemName: "arrow.uturn.backward", color: Color("FunctionKey"), action: calculator.undo)
                        .accessibilityLabel("1つ戻る")
                        .accessibilityIdentifier("key.undo")
                        .disabled(!calculator.canUndo)
                        .opacity(calculator.canUndo ? 1 : 0.5)
                        .padding(.bottom, 3)
                    TextKey(title: String(localized: "坪"), identifier: "tsubo", height: 27, color: Color("FunctionKey"),
                             cornerRadius: 5, action: {
                        calculator.insertFactor(FactorSettings.number(tsubo) ?? Decimal(3305) / 1000)
                    })
                    .padding(.bottom, 3)
                    TextKey(title: String(localized: "税"), identifier: "tax", height: 27, color: Color("FunctionKey"),
                             cornerRadius: 5, action: {
                        calculator.insertFactor(1 + (FactorSettings.number(tax) ?? 10) / 100)
                    })
                        .padding(.bottom, 3)
                    SymbolKey(systemName: "arrow.turn.right.up", height: 140, color: Color("EnterKey"), action: {
                        calculator.enter()
                    })
                        .accessibilityIdentifier("key.enter")
                    .padding(.bottom, 3)
                }
                VStack {
                    HStack {
                        TextKey(title: "7", action: {
                            calculator.inputDigits("7")})
                            .padding(.bottom, 3)
                        TextKey(title: "8", action: {
                            calculator.inputDigits("8")})
                            .padding(.bottom, 3)
                        TextKey(title: "9", action: {
                            calculator.inputDigits("9")})
                            .padding(.bottom, 3)
                    }
                    HStack {
                        TextKey(title: "4", action: {
                            calculator.inputDigits("4")})
                            .padding(.bottom, 3)
                        TextKey(title: "5", action: {
                            calculator.inputDigits("5")})
                            .padding(.bottom, 3)
                        TextKey(title: "6", action: {
                            calculator.inputDigits("6")})
                            .padding(.bottom, 3)
                    }
                    HStack {
                        TextKey(title: "1", action: {
                            calculator.inputDigits("1")})
                            .padding(.bottom, 3)
                        TextKey(title: "2", action: {
                            calculator.inputDigits("2")})
                            .padding(.bottom, 3)
                        TextKey(title: "3", action: {
                            calculator.inputDigits("3")})
                            .padding(.bottom, 3)
                    }
                    HStack {
                        TextKey(title: "0", action: {
                            calculator.inputDigits("0")})
                            .padding(.bottom, 3)
                        TextKey(title: "00", action: {
                            calculator.inputDigits("00")})
                            .padding(.bottom, 3)
                        TextKey(title: ".", action: {
                            calculator.inputDecimalPoint()
                        })
                            .padding(.bottom, 3)

                    }
                }
                VStack {
                    TextKey(title: "÷", color: Color("OperatorKey"), action: {
                        calculator.calculate("/")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "×", color: Color("OperatorKey"), action: {
                        calculator.calculate("*")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "-", color: Color("OperatorKey"), action: {
                        calculator.calculate("-")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "+", color: Color("OperatorKey"), action: {
                        calculator.calculate("+")
                    })
                        .padding(.bottom, 3)
                }
            }
            HStack {
                VStack(spacing: 11) {
                    SymbolKey(systemName: "plus.forwardslash.minus", height: 27, color: Color("FunctionKey"),
                              cornerRadius: 5, action: calculator.toggleSign)
                        .accessibilityLabel("符号を反転")
                        .accessibilityIdentifier("key.sign")
                    SymbolKey(systemName: "arrow.left.and.right", height: 27, color: Color("FunctionKey"),
                              cornerRadius: 5, action: calculator.swapXY)
                        .accessibilityLabel("XとYを入れ替え")
                        .accessibilityIdentifier("key.swap")
                }
                .padding(.bottom, 3)
                SymbolKey(systemName: "delete.left", color: Color("FunctionKey"), action: {
                    calculator.deleteLastCharacter()

                })
                    .accessibilityIdentifier("key.backspace")
                    .padding(.bottom, 3)
                SymbolKey(systemName: "arrowtriangle.down", color: Color("FunctionKey"), action: {
                    calculator.drop()
                })
                    .accessibilityIdentifier("key.drop")
                    .padding(.bottom, 3)
                SymbolKey(label: "AC", systemName: "clear", width: 140, color: Color("ClearKey"), action: {
                    calculator.clearAll()
                })
                    .accessibilityIdentifier("key.clear")
                    .padding(.bottom, 3)
            }
        }
    }
}
struct TextKey: View {
    var title: String
    var identifier: String? = nil
    var width: CGFloat = 65
    var height: CGFloat = 65
    var color: Color = Color("DarkGray")
    var cornerRadius: CGFloat = 10
    var action: () -> Void
        
    var body: some View {
        Button(title) {
            self.action()
        }
        .accessibilityIdentifier("key.\(identifier ?? title)")
        .buttonStyle(CalculatorKeyStyle(height: height, width: width, color: color, cornerRadius: cornerRadius))
    }
}
struct SymbolKey: View {
    var label: String?
    var systemName: String
    var width: CGFloat = 65
    var height: CGFloat = 65
    var color: Color = Color("DarkGray")
    var cornerRadius: CGFloat = 10
    var action: () -> Void
        
    var body: some View {
        Button(action: action){
            if label != nil {
                Label(label!, systemImage: systemName)
//                Image(systemName: systemName)
//                Text(label!)
            } else {
            Image(systemName: systemName)
                
            }
        }
        .buttonStyle(CalculatorKeyStyle(height: height, width: width, color: color, cornerRadius: cornerRadius))
    }
}
struct CalculatorKeyStyle: ButtonStyle {
    var height: CGFloat = 65
    var width: CGFloat = 65
    var color: Color = Color("DarkGray")
    var cornerRadius: CGFloat = 10
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .frame(width: width, height: height)
            .foregroundStyle(Color.white)
            .background {
                color.overlay(Color.black.opacity(configuration.isPressed ? 0.25 : 0))
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .circular))
    }
}
struct KeyboardViewPreviews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
