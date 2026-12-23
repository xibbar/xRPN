//
//  xRPNApp.swift
//  xRPN
//
//  Created by fujioka on 2021/12/27.
//

import SwiftUI



@main
struct xRPNApp: App {
    private let store: UserDefaults = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-xRPN-UI-Test") {
            let name = "xRPN.UITests"
            let isolated = UserDefaults(suiteName: name)!
            if args.contains("-xRPN-Reset") { isolated.removePersistentDomain(forName: name) }
            return isolated
        }
        #endif
        return .standard
    }()

    var body: some Scene {
        WindowGroup {
            ContentView(defaults: store).defaultAppStorage(store)
        }
    }
}
