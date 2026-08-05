import Combine
import Foundation
import OSLog

class WeatherService: ObservableObject {
    static let shared = WeatherService()

    private let session: URLSession

    @Published var currentWeather: WeatherData?
    @Published var isChangingLocation = false
    @Published var errorMessage: String?

    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "WeatherService")

    init(session: URLSession = .shared) {
        self.session = session
    }

    private let baseURL = "https://api.open-meteo.com/v1/forecast"
    private var refreshCancellable: AnyCancellable?
    private var locationCancellable: AnyCancellable?
    private var lastFetchedLocation: (lat: Double, lon: Double)?

    private var apiURL: URL? {
        guard let lat = LocationService.shared.latitude,
              let lon = LocationService.shared.longitude else { return nil }
        var components = URLComponents(string: baseURL)
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(lat)),
            URLQueryItem(name: "longitude", value: String(lon)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code,uv_index,precipitation_probability"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,weather_code"),
            URLQueryItem(name: "forecast_days", value: "7"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        return components?.url
    }

    func fetchWeather() async throws -> WeatherData {
        guard let url = apiURL else {
            throw URLError(.badURL)
        }

        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)

        let current = response.current
        let uvIndex = findCurrentUVIndex(response: response, currentTime: current.time)

        let timeString = String(current.time.suffix(5))
        let hourString = String(current.time.dropFirst(11).prefix(2))
        let hour = Int(hourString) ?? 12

        if let lat = LocationService.shared.latitude, let lon = LocationService.shared.longitude {
            lastFetchedLocation = (lat, lon)
        }

        return WeatherData(
            temperature: current.temperature2m,
            humidity: current.relativeHumidity2m,
            windSpeed: current.windSpeed10m,
            uvIndex: uvIndex,
            condition: WeatherCondition.from(wmoCode: current.weatherCode),
            locationTimeString: timeString,
            locationHour: hour,
            utcOffsetSeconds: response.utcOffsetSeconds,
            hourlyForecast: ForecastBuilder.buildHourly(response: response, currentTime: current.time),
            dailyForecast: ForecastBuilder.buildDaily(response: response)
        )
    }

    func currentWeatherForContext() async -> WeatherData? {
        guard let lat = LocationService.shared.latitude,
              let lon = LocationService.shared.longitude else {
            return currentWeather
        }
        if let last = lastFetchedLocation, last.lat == lat, last.lon == lon {
            return currentWeather
        }
        if let data = try? await fetchWeather() {
            currentWeather = data
            return data
        }
        return currentWeather
    }

    func startAutoRefresh(interval: TimeInterval = 300) {
        stopAutoRefresh()
        refreshCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { self?.refresh() }
            }
        observeLocation()
    }

    func stopAutoRefresh() {
        refreshCancellable?.cancel()
        refreshCancellable = nil
        locationCancellable?.cancel()
        locationCancellable = nil
    }

    deinit {
        stopAutoRefresh()
    }

    func updateLocation(_ name: String) async {
        await LocationService.shared.updateLocation(name)
        refresh()
    }

    func updateLocation(_ name: String, latitude: Double, longitude: Double, country: String = "", fullLocation: String? = nil) async {
        await LocationService.shared.updateLocation(name: name, latitude: latitude, longitude: longitude, country: country, fullLocation: fullLocation)
        refresh()
    }

    private func refresh() {
        Task {
            do {
                currentWeather = try await fetchWeather()
                errorMessage = nil
            } catch {
                Self.logger.error("Weather fetch failed: \(error.localizedDescription)")
                if let urlError = error as? URLError {
                    errorMessage = WeatherError.networkFailed(underlying: urlError).errorDescription
                } else if error is DecodingError {
                    errorMessage = WeatherError.decodingFailed(underlying: error).errorDescription
                } else {
                    errorMessage = WeatherError.unknown(underlying: error).errorDescription
                }
            }
        }
    }

    private func observeLocation() {
        locationCancellable = LocationService.shared.$latitude
            .combineLatest(LocationService.shared.$longitude)
            .sink { [weak self] lat, lon in
                guard lat != nil, lon != nil else { return }
                Task { self?.refresh() }
            }
    }

    private func findCurrentUVIndex(response: OpenMeteoResponse, currentTime: String) -> Double {
        guard let hourly = response.hourly else { return 0 }

        let currentHour = currentTime.prefix(13)

        for (index, timeString) in hourly.time.prefix(hourly.uvIndex.count).enumerated() {
            guard index < hourly.uvIndex.count else { break }
            if timeString.prefix(13) == currentHour {
                return hourly.uvIndex[index]
            }
        }

        return 0
    }
}

extension WeatherService: WeatherServiceProtocol {}
