import Foundation

enum WeatherError: LocalizedError {
    case networkFailed(underlying: Error)
    case decodingFailed(underlying: Error)
    case locationNotFound(query: String)
    case geocodingFailed(underlying: Error)
    case configLoadFailed
    case configSaveFailed
    case unknown(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .networkFailed:
            "Unable to reach the weather server. Check your connection."
        case .decodingFailed:
            "Received unexpected data from the weather server."
        case .locationNotFound(let query):
            "Could not find a location matching \"\(query)\"."
        case .geocodingFailed:
            "Could not determine your location coordinates."
        case .configLoadFailed:
            "Could not load saved settings. Using defaults."
        case .configSaveFailed:
            "Could not save your settings."
        case .unknown:
            "An unexpected error occurred."
        }
    }
}
