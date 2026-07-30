import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var weatherService: WeatherService
    @EnvironmentObject private var settingsService: SettingsService

    var body: some View {
        WeatherCard(weatherData: weatherService.currentWeather)
            .onAppear {
                weatherService.startAutoRefresh(interval: settingsService.config.refreshInterval)
            }
            .onDisappear {
                weatherService.stopAutoRefresh()
            }
    }
}

#Preview {
    ContentView()
        .environmentObject(MockWeatherService())
        .environmentObject(MockLocationService())
        .environmentObject(MockSettingsService())
        .environmentObject(ClockService())
        .frame(width: 800, height: 600)
}
