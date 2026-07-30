import Foundation

protocol WeatherServiceProtocol: AnyObject {
    var currentWeather: WeatherData? { get set }
    var isChangingLocation: Bool { get set }
    func fetchWeather() async throws -> WeatherData
    func startAutoRefresh(interval: TimeInterval)
    func stopAutoRefresh()
    func updateLocation(_ name: String) async
    func updateLocation(_ name: String, latitude: Double, longitude: Double, country: String, fullLocation: String?) async
}
