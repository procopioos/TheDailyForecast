import Foundation

extension WeatherCondition {
    static func from(wmoCode: Int) -> WeatherCondition {
        switch wmoCode {
        case 0, 1, 2, 3:
            .sunny
        case 45, 48:
            .cloudy
        case 51, 53, 55, 56, 57:
            .drizzle
        case 61, 63, 65, 66, 67, 80, 81, 82:
            .rainy
        case 71, 73, 75, 77, 85, 86:
            .snowy
        case 95, 96, 99:
            .stormy
        default:
            .cloudy
        }
    }
}
