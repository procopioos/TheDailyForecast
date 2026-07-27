import SwiftUI

enum WeatherCondition: String, CaseIterable {
    case sunny, cloudy, rainy, snowy, stormy

    var textColor: Color {
        switch self {
        case .snowy: .black
        case .sunny, .cloudy, .rainy, .stormy: .white
        }
    }

    var secondaryTextColor: Color {
        switch self {
        case .snowy: .black.opacity(0.6)
        case .sunny, .cloudy, .rainy, .stormy: .white.opacity(0.7)
        }
    }

    var panelColor: Color {
        switch self {
        case .sunny: .cyan
        case .cloudy: .gray
        case .rainy: .indigo
        case .snowy: .cyan
        case .stormy: .indigo
        }
    }

    var name: String {
        switch self {
        case .sunny: "Sunny"
        case .cloudy: "Cloudy"
        case .rainy: "Rainy"
        case .snowy: "Snowy"
        case .stormy: "Stormy"
        }
    }
}
