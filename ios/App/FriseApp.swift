import SwiftUI
import FriseKit
import FriseUI

@main
struct FriseApp: App {
    @State private var store = FriseStore()
    var body: some Scene {
        WindowGroup {
            FriseRootView(store: store)
        }
    }
}
