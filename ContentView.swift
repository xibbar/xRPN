//
//  ContentView.swift
//  xRPN
//
//  Created by fujioka on 2021/12/27.
//

import SwiftUI


struct ContentView: View {
    @StateObject private var calculator = CalculatorModel()

    var body: some View {
        VStack {
            HStack {
                Spacer()
                StackEditButton()
                    .padding()
            }
            DisplayView()
            KeyboardView()
        }
        .environmentObject(calculator)
        .environment(\.editMode, $calculator.editMode)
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
