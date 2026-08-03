import SwiftUI

enum WeatherCondition: String, CaseIterable, Sendable {
    case sunny, cloudy, drizzle, rainy, snowy, stormy

    var theme: WeatherTheme {
        switch self {
        case .sunny: .sunny
        case .cloudy: .cloudy
        case .drizzle: .drizzle
        case .rainy: .rainy
        case .snowy: .snowy
        case .stormy: .stormy
        }
    }

    var name: String {
        switch self {
        case .sunny: "Sunny"
        case .cloudy: "Cloudy"
        case .drizzle: "Drizzle"
        case .rainy: "Rainy"
        case .snowy: "Snowy"
        case .stormy: "Stormy"
        }
    }

    var systemImage: String {
        switch self {
        case .sunny: "sun.max.fill"
        case .cloudy: "cloud.fill"
        case .drizzle: "cloud.drizzle.fill"
        case .rainy: "cloud.rain.fill"
        case .snowy: "cloud.snow.fill"
        case .stormy: "cloud.bolt.rain.fill"
        }
    }
}
