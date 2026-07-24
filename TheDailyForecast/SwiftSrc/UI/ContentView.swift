import SwiftUI

struct ContentView: View {
    @StateObject private var weatherService = WeatherService.shared

    var body: some View {
        WeatherCard(weatherData: weatherService.currentWeather)
            .onAppear {
                weatherService.startAutoRefresh()
            }
    }
}

#Preview {
    ContentView()
        .frame(width: 800, height: 600)
}
