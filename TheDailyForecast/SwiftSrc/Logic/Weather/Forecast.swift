import Foundation

struct HourlyForecastEntry: Identifiable, Sendable {
    let id: Int
    let hour: Int
    let temperature: Double
    let uvIndex: Double
    let precipitationProbability: Int?
    let condition: WeatherCondition

    func formattedTemperature(unit: TemperatureUnit) -> String {
        switch unit {
        case .celsius:
            "\(Int(temperature))°C"
        case .fahrenheit:
            "\(Int(temperature * 9 / 5 + 32))°F"
        }
    }
}

struct DailyForecastEntry: Identifiable, Sendable {
    let id: String
    let date: String
    let temperatureMin: Double
    let temperatureMax: Double
    let condition: WeatherCondition

    func formattedTemperature(unit: TemperatureUnit) -> String {
        switch unit {
        case .celsius:
            "\(Int(temperatureMin))° / \(Int(temperatureMax))°"
        case .fahrenheit:
            "\(Int(temperatureMin * 9 / 5 + 32))° / \(Int(temperatureMax * 9 / 5 + 32))°"
        }
    }
}

enum ForecastBuilder {
    static func buildHourly(response: OpenMeteoResponse, currentTime: String, count: Int = 24) -> [HourlyForecastEntry] {
        guard let hourly = response.hourly else { return [] }

        let currentHour = currentTime.prefix(13)
        guard let startIndex = hourly.time.firstIndex(where: { $0.prefix(13) == currentHour }) else { return [] }

        let endIndex = min(startIndex + count, hourly.time.count)
        guard endIndex >= startIndex else { return [] }

        var entries: [HourlyForecastEntry] = []
        for index in startIndex..<endIndex {
            guard index < hourly.temperature2m.count,
                  index < hourly.weatherCode.count else { break }
            guard let hour = Int(hourly.time[index].dropFirst(11).prefix(2)) else { continue }

            entries.append(HourlyForecastEntry(
                id: index,
                hour: hour,
                temperature: hourly.temperature2m[index],
                uvIndex: index < hourly.uvIndex.count ? hourly.uvIndex[index] : 0,
                precipitationProbability: hourly.precipitationProbability.map { index < $0.count ? $0[index] : nil } ?? nil,
                condition: WeatherCondition.from(wmoCode: hourly.weatherCode[index])
            ))
        }

        return entries
    }

    static func buildDaily(response: OpenMeteoResponse) -> [DailyForecastEntry] {
        guard let daily = response.daily else { return [] }

        return daily.time.enumerated().compactMap { index, time in
            guard index < daily.temperature2mMax.count,
                  index < daily.temperature2mMin.count,
                  index < daily.weatherCode.count else { return nil }
            return DailyForecastEntry(
                id: time,
                date: time,
                temperatureMin: daily.temperature2mMin[index],
                temperatureMax: daily.temperature2mMax[index],
                condition: WeatherCondition.from(wmoCode: daily.weatherCode[index])
            )
        }
    }
}
