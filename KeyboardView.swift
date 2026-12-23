//
//  KeyboardView.swift
//  xRPN
//
//  Created by fujioka on 2022/02/11.
//

import SwiftUI

struct KeyboardView: View {
    var keySize: CGFloat = 65

    @EnvironmentObject private var calculator: CalculatorModel

    @AppStorage("taxPercent") private var tax = "10"
    @AppStorage("tsuboFactor") private var tsubo = "3.305"

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                VStack(spacing: 8) {
                    SymbolKey(size: keySize, systemName: "arrow.uturn.backward", color: Color.gray, action: calculator.undo)
                        .accessibilityLabel("1つ戻る")
                        .accessibilityIdentifier("key.undo")
                        .disabled(!calculator.canUndo)
                        .opacity(calculator.canUndo ? 1 : 0.5)
                        .padding(.bottom, 3)
                    TextKey(size: keySize, title: String(localized: "坪"), identifier: "tsubo", height: (keySize - 11) / 2, color: Color.gray,
                             cornerRadius: 5, action: {
                        calculator.insertFactor(FactorSettings.number(tsubo) ?? Decimal(3305) / 1000)
                    })
                    .padding(.bottom, 3)
                    TextKey(size: keySize, title: String(localized: "税"), identifier: "tax", height: (keySize - 11) / 2, color: Color.gray,
                             cornerRadius: 5, action: {
                        calculator.insertFactor(1 + (FactorSettings.number(tax) ?? 10) / 100)
                    })
                        .padding(.bottom, 3)
                    SymbolKey(size: keySize, systemName: "arrow.turn.right.up", height: 2 * keySize + 10, color: Color.green, action: {
                        calculator.enter()
                    })
                        .accessibilityIdentifier("key.enter")
                    .padding(.bottom, 3)
                }
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        TextKey(size: keySize, title: "7", action: {
                            calculator.inputDigits("7")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "8", action: {
                            calculator.inputDigits("8")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "9", action: {
                            calculator.inputDigits("9")})
                            .padding(.bottom, 3)
                    }
                    HStack(spacing: 8) {
                        TextKey(size: keySize, title: "4", action: {
                            calculator.inputDigits("4")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "5", action: {
                            calculator.inputDigits("5")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "6", action: {
                            calculator.inputDigits("6")})
                            .padding(.bottom, 3)
                    }
                    HStack(spacing: 8) {
                        TextKey(size: keySize, title: "1", action: {
                            calculator.inputDigits("1")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "2", action: {
                            calculator.inputDigits("2")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "3", action: {
                            calculator.inputDigits("3")})
                            .padding(.bottom, 3)
                    }
                    HStack(spacing: 8) {
                        TextKey(size: keySize, title: "0", action: {
                            calculator.inputDigits("0")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: "00", action: {
                            calculator.inputDigits("00")})
                            .padding(.bottom, 3)
                        TextKey(size: keySize, title: ".", action: {
                            calculator.inputDecimalPoint()
                        })
                            .padding(.bottom, 3)

                    }
                }
                VStack(spacing: 8) {
                    TextKey(size: keySize, title: "÷", color: Color.orange, action: {
                        calculator.calculate("/")
                    })
                        .padding(.bottom, 3)
                    TextKey(size: keySize, title: "×", color: Color.orange, action: {
                        calculator.calculate("*")
                    })
                        .padding(.bottom, 3)
                    TextKey(size: keySize, title: "-", color: Color.orange, action: {
                        calculator.calculate("-")
                    })
                        .padding(.bottom, 3)
                    TextKey(size: keySize, title: "+", color: Color.orange, action: {
                        calculator.calculate("+")
                    })
                        .padding(.bottom, 3)
                }
            }
            HStack(spacing: 8) {
                VStack(spacing: 11) {
                    SymbolKey(size: keySize, systemName: "plus.forwardslash.minus", height: (keySize - 11) / 2, color: Color.gray,
                              cornerRadius: 5, action: calculator.toggleSign)
                        .accessibilityLabel("符号を反転")
                        .accessibilityIdentifier("key.sign")
                    SymbolKey(size: keySize, systemName: "arrow.left.and.right", height: (keySize - 11) / 2, color: Color.gray,
                              cornerRadius: 5, action: calculator.swapXY)
                        .accessibilityLabel("XとYを入れ替え")
                        .accessibilityIdentifier("key.swap")
                }
                .padding(.bottom, 3)
                SymbolKey(size: keySize, systemName: "delete.left", color: Color.gray, action: {
                    calculator.deleteLastCharacter()

                })
                    .accessibilityIdentifier("key.backspace")
                    .padding(.bottom, 3)
                SymbolKey(size: keySize, systemName: "arrowtriangle.down", color: Color.gray, action: {
                    calculator.drop()
                })
                    .accessibilityIdentifier("key.drop")
                    .padding(.bottom, 3)
                SymbolKey(size: keySize, label: "AC", systemName: "clear", width: 2 * keySize + 10, color: Color.pink, action: {
                    calculator.clearAll()
                })
                    .accessibilityIdentifier("key.clear")
                    .padding(.bottom, 3)
            }
        }
    }
}
struct TextKey: View {
    let size: CGFloat
    var title: String
    var identifier: String? = nil
    var width: CGFloat?
    var height: CGFloat?
    var color: Color = Color("DarkGray")
    var cornerRadius: CGFloat = 10
    var action: () -> Void
        
    var body: some View {
        Button(title) {
            self.action()
        }
        .accessibilityIdentifier("key.\(identifier ?? title)")
        .buttonStyle(CalculatorKeyStyle(height: height ?? size, width: width ?? size, color: color, cornerRadius: cornerRadius))
    }
}
struct SymbolKey: View {
    let size: CGFloat
    var label: String?
    var systemName: String
    var width: CGFloat?
    var height: CGFloat?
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
        .buttonStyle(CalculatorKeyStyle(height: height ?? size, width: width ?? size, color: color, cornerRadius: cornerRadius))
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
