import SwiftUI

enum WeatherCondition: String, CaseIterable {
    case sunny, cloudy, rainy, snowy, stormy

    var textColor: Color {
        switch self {
        case .snowy: return .black
        case .sunny, .cloudy, .rainy, .stormy: return .white
        }
    }

    var secondaryTextColor: Color {
        switch self {
        case .snowy: return .black.opacity(0.6)
        case .sunny, .cloudy, .rainy, .stormy: return .white.opacity(0.7)
        }
    }

    var panelColor: Color {
        switch self {
        case .sunny:  return .cyan
        case .cloudy: return .gray
        case .rainy:  return .indigo
        case .snowy:  return .cyan
        case .stormy: return .indigo
        }
    }

    var name: String {
        switch self {
        case .sunny:  return "Sunny"
        case .cloudy: return "Cloudy"
        case .rainy:  return "Rainy"
        case .snowy:  return "Snowy"
        case .stormy: return "Stormy"
        }
    }
}
