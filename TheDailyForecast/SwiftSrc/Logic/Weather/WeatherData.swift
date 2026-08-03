import Foundation

struct WeatherData: Sendable {
    let temperature: Double
    let humidity: Int
    let windSpeed: Double
    let uvIndex: Double
    let condition: WeatherCondition
    let locationTimeString: String
    let locationHour: Int
    let utcOffsetSeconds: Int?
    let hourlyForecast: [HourlyForecastEntry]
    let dailyForecast: [DailyForecastEntry]

    func formattedTemperature(unit: TemperatureUnit) -> String {
        switch unit {
        case .celsius:
            "\(Int(temperature))°C"
        case .fahrenheit:
            "\(Int(temperature * 9 / 5 + 32))°F"
        }
    }
}
