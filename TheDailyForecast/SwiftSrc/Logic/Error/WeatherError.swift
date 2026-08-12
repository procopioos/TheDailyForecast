import Foundation

enum WeatherError: LocalizedError {
    case missingLocation
    case networkFailed(underlying: Error)
    case decodingFailed(underlying: Error)
    case locationNotFound(query: String)
    case geocodingFailed(underlying: Error)
    case unknown(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .missingLocation:
            "Select a city in Settings to see its forecast."
        case .networkFailed:
            "Unable to reach the weather server. Check your connection."
        case .decodingFailed:
            "Received unexpected data from the weather server."
        case .locationNotFound(let query):
            "Could not find a location matching \"\(query)\"."
        case .geocodingFailed:
            "Could not determine your location coordinates."
        case .unknown:
            "An unexpected error occurred."
        }
    }
}
