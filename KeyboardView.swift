//
//  KeyboardView.swift
//  xRPN
//
//  Created by fujioka on 2022/02/11.
//

import SwiftUI

struct KeyboardView: View {
    @EnvironmentObject private var calculator: CalculatorModel
    @Environment(\.editMode) var editMode

    var body: some View {
        VStack {
            HStack {
                VStack {
                    SymbolKey(systemName: "questionmark", height: 27, color: Color.gray, cornerRadius: 5, action: {
                        
                    })
                    .padding(.bottom, 3)
                    SymbolKey(systemName: "airplane", height: 27, color: Color.gray,
                             cornerRadius: 5, action: {
                        
                    })
                        .padding(.bottom, 3)
                    SymbolKey(systemName: "building.2", height: 27, color: Color.gray,
                             cornerRadius: 5, action: {
                        calculator.insertTsuboFactor()
                    })
                    .padding(.bottom, 3)
                    SymbolKey(systemName: "yensign.square", height: 27, color: Color.gray,
                             cornerRadius: 5, action: {
                        calculator.insertTaxFactor()
                    })
                        .padding(.bottom, 3)
                    SymbolKey(systemName: "arrow.turn.right.up", height: 140, color: Color.green, action: {
                        calculator.enter()
                    })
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
                    TextKey(title: "÷", color: Color.orange, action: {
                        calculator.calculate("/")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "×", color: Color.orange, action: {
                        calculator.calculate("*")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "-", color: Color.orange, action: {
                        calculator.calculate("-")
                    })
                        .padding(.bottom, 3)
                    TextKey(title: "+", color: Color.orange, action: {
                        calculator.calculate("+")
                    })
                        .padding(.bottom, 3)
                }
            }
            HStack {
                SymbolKey(systemName: "arrow.left.and.right", color: Color.gray, action: {
                    calculator.swapXY()
                })
                    .padding(.bottom, 3)
                SymbolKey(systemName: "delete.left", color: Color.gray, action: {
                    calculator.deleteLastCharacter()

                })
                    .padding(.bottom, 3)
                SymbolKey(systemName: "arrowtriangle.down", color: Color.gray, action: {
                    calculator.drop()
                })
                    .padding(.bottom, 3)
                SymbolKey(label: "AC", systemName: "clear", width: 140, color: Color.pink, action: {
                    calculator.clearAll()
                })
                    .padding(.bottom, 3)
            }
        }
    }
}
struct TextKey: View {
    var title: String
    var width: CGFloat = 65
    var height: CGFloat = 65
    var color: Color = Color("DarkGray")
    var pressedColor: Color = .white
    var cornerRadius: CGFloat = 10
    var action: () -> Void
        
    var body: some View {
        Button(title) {
            self.action()
        }
        .buttonStyle(CalculatorKeyStyle(height: height, width: width, color: color, pressedColor: pressedColor, cornerRadius: cornerRadius))
    }
}
struct SymbolKey: View {
    var label: String?
    var systemName: String
    var width: CGFloat = 65
    var height: CGFloat = 65
    var color: Color = Color("DarkGray")
    var pressedColor: Color = .white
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
        .buttonStyle(CalculatorKeyStyle(height: height, width: width, color: color, pressedColor: pressedColor, cornerRadius: cornerRadius))
    }
}
struct CalculatorKeyStyle: ButtonStyle {
    var height: CGFloat = 65
    var width: CGFloat = 65
    var color: Color = Color("DarkGray")
    var pressedColor: Color = .white
    var cornerRadius: CGFloat = 10
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .frame(width: width, height: height)
            .foregroundStyle(Color.white)
            .background(configuration.isPressed ? pressedColor : color )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .circular))
    }
}
/// オリジナルEditButton
struct StackEditButton: View {
    private let feedbackGenerator = UINotificationFeedbackGenerator()
    @Environment(\.editMode) var editMode
    @EnvironmentObject private var calculator: CalculatorModel

    var body: some View {
        Button(action: {
            guard calculator.commitEntry() else { return }
            if editMode?.wrappedValue.isEditing == true {
                editMode?.wrappedValue = .inactive
            } else {
                editMode?.wrappedValue = .active
            }
            if calculator.stack.count == 0 {
                feedbackGenerator.notificationOccurred(.warning)
            }
        }) {
            if editMode?.wrappedValue.isEditing == true {
                Image(systemName: "checkmark")
            } else {
                Image(systemName: "pencil")
            }
        }
    }
}

struct KeyboardViewPreviews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
