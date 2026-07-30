import Foundation

class MockWeatherService: WeatherService {
    init(weather: WeatherData? = nil) {
        super.init(session: .shared)
        currentWeather = weather
    }
}

class MockLocationService: LocationService {
    init(locationName: String? = "London", country: String? = "United Kingdom", latitude: Double? = 51.5, longitude: Double? = -0.13) {
        super.init()
        self.locationName = locationName
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.fullLocation = locationName
    }
}

class MockSettingsService: SettingsService {
    override init() {
        super.init()
        config = AppConfig.default
    }
}
