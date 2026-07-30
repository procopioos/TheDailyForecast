// The Daily Forecast
// @procopioos

import SwiftUI

@main struct Main: App {

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(WeatherService.shared)
                .environmentObject(LocationService.shared)
                .environmentObject(SettingsService.shared)
                .environmentObject(ClockService())
                .frame(width: 800, height: 600)
        }
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
    }
}
