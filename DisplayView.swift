//
//  DisplayView.swift
//  xRPN
//
//  Created by 藤岡岳之 on 2022/01/27.
//

import SwiftUI

struct DisplayView: View {
    let feedbackGenerator = UINotificationFeedbackGenerator()
    let formatter = NumberFormatter()
    @EnvironmentObject private var calculator: CalculatorModel
    @Environment(\.editMode) var editMode
    init () {
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.maximumFractionDigits = 7
    }
    var body: some View {
        List {
            if calculator.stack.count == 0 && calculator.entry == "" {
                Text("0")
                    .font(.largeTitle)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .foregroundStyle(.blue)
                    .rotationEffect(Angle(degrees: 180))

                

            } else if calculator.entry != "" {
                Text(calculator.formattedEntry).font(.largeTitle)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .foregroundStyle(Color.orange)
                    .rotationEffect(Angle(degrees: 180))
            }
            ForEach(Array(calculator.stack.enumerated()), id: \.offset) { _, number in
                self.stackRow(number)
            }
            .onMove(perform: move)
            .onDelete(perform: delete)
            .rotationEffect(Angle(degrees: 180))
//            .onLongPressGesture{
//                print("Long Tapped.")
//                toggleEditMode()
//            }
        }
        .onTapGesture(count: 2){
            print("Long Tapped.")
            toggleEditMode()
        }
        .rotationEffect(Angle(degrees: 180))

    }
    func toggleEditMode(){
        if editMode?.wrappedValue.isEditing == true {
            editMode?.wrappedValue = .inactive
            self.feedbackGenerator.notificationOccurred(.success)
            print("inactive")
        } else {
            if calculator.stack.count < 1 {
                self.feedbackGenerator.notificationOccurred(.warning)
            } else if calculator.stack.count == 1 && calculator.entry == "" {
                self.feedbackGenerator.notificationOccurred(.warning)
            } else {
                guard calculator.commitEntry() else { return }
                editMode?.wrappedValue = .active
                print("active")
                self.feedbackGenerator.notificationOccurred(.success)
            }
        }
    }
    func move(from source: IndexSet, to destination: Int) {
        calculator.move(source, to: destination)
    }
    func delete(from source: IndexSet) {
        calculator.remove(source)
    }
    func stackRow(_ number: Decimal) -> AnyView {
        let color:Color
        let numberString:String
        color = Color("DisplayLetter")
        numberString = formattedNumber(number)

        return AnyView(Text(numberString)
                        .font(.largeTitle)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .foregroundStyle(color)
        )
    }
    func formattedNumber(_ number: Decimal) -> String {
        return formatter.string(from: number as NSDecimalNumber)!
    }
}

struct DisplayViewPreviews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
