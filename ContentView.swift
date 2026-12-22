//
//  ContentView.swift
//  xRPN
//
//  Created by fujioka on 2021/12/27.
//

import SwiftUI
let feedbackGenerator = UINotificationFeedbackGenerator()


struct ContentView: View {
//    @Environment(\.editMode) var editMode

    @ObservedObject var calculator = CalculatorModel()




    var body: some View {
        VStack {
            HStack {
                Spacer()
                StackEditButton().environmentObject(calculator)
                    .padding()
            }
            Spacer()
            DisplayView().environmentObject(calculator)
            //常にeditMode
            //.environment(\.editMode, .constant(EditMode.active))
            KeyboardView().environmentObject(calculator)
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
