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
    private var fetchTask: Task<WeatherData?, Never>?
    private var fetchGeneration = 0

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
            throw WeatherError.missingLocation
        }

        let (data, _) = try await session.data(from: url)
        let response = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)

        let current = response.current
        let uvIndex = findCurrentUVIndex(response: response, currentTime: current.time)

        let timeString = String(current.time.suffix(5))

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
        return await performRefresh()
    }

    func startAutoRefresh(interval: TimeInterval = 300) {
        stopAutoRefresh()
        refreshCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refresh()
            }
        observeLocation()
    }

    func stopAutoRefresh() {
        refreshCancellable?.cancel()
        refreshCancellable = nil
        locationCancellable?.cancel()
        locationCancellable = nil
    }

    func updateLocation(_ name: String) async -> WeatherData? {
        await LocationService.shared.updateLocation(name)
        return await startFetch()
    }

    func updateLocation(_ name: String, latitude: Double, longitude: Double, country: String = "", fullLocation: String? = nil) async -> WeatherData? {
        await LocationService.shared.updateLocation(name: name, latitude: latitude, longitude: longitude, country: country, fullLocation: fullLocation)
        return await startFetch()
    }

    private func refresh() {
        Task { [weak self] in
            _ = await self?.startFetch()
        }
    }

    @discardableResult
    private func startFetch() async -> WeatherData? {
        fetchGeneration += 1
        let generation = fetchGeneration
        fetchTask?.cancel()
        let task = Task<WeatherData?, Never> { [weak self] in
            guard let self else { return nil }
            guard generation == self.fetchGeneration, !Task.isCancelled else { return nil }
            return await self.performRefresh()
        }
        fetchTask = task
        let result = await task.value
        if fetchGeneration == generation {
            fetchTask = nil
        }
        return result
    }

    @discardableResult
    private func performRefresh() async -> WeatherData? {
        do {
            let data = try await fetchWeather()
            if !Task.isCancelled {
                currentWeather = data
                errorMessage = nil
            }
            return data
        } catch {
            handleFetchError(error)
            return nil
        }
    }

    private func handleFetchError(_ error: Error) {
        Self.logger.error("Weather fetch failed: \(error.localizedDescription)")
        if let weatherError = error as? WeatherError {
            errorMessage = weatherError.errorDescription
        } else if error is URLError {
            errorMessage = WeatherError.networkFailed(underlying: error).errorDescription
        } else if error is DecodingError {
            errorMessage = WeatherError.decodingFailed(underlying: error).errorDescription
        } else {
            errorMessage = WeatherError.unknown(underlying: error).errorDescription
        }
    }

    private func observeLocation() {
        locationCancellable = LocationService.shared.$latitude
            .combineLatest(LocationService.shared.$longitude)
            .sink { [weak self] lat, lon in
                guard lat != nil, lon != nil else { return }
                self?.refresh()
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
