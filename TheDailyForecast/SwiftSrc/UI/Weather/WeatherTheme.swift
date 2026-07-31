import SwiftUI

struct WeatherTheme {
    let textColor: Color
    let secondaryTextColor: Color
    let panelColor: Color
    let skyColors: [Color]
    let nightSkyColors: [Color]
    let conditionDarkColor: Color
    let fogColor: Color
    let fogBaseOpacity: Double
    let panelGradientColors: [Color]
    let bubbleGradientColors: [Color]
    let sunIconColor: Color
    let sendButtonColor: Color
    let shadowColor: Color
    let linkColor: Color

    static let sunny = WeatherTheme(
        textColor: .white,
        secondaryTextColor: .white.opacity(0.7),
        panelColor: .cyan,
        skyColors: [
            Color(red: 0.05, green: 0.15, blue: 0.45),
            Color(red: 0.15, green: 0.35, blue: 0.7),
            Color(red: 0.35, green: 0.6, blue: 0.9),
            Color(red: 0.65, green: 0.82, blue: 0.98),
        ],
        nightSkyColors: [
            Color(red: 0.02, green: 0.02, blue: 0.08),
            Color(red: 0.05, green: 0.08, blue: 0.2),
            Color(red: 0.1, green: 0.15, blue: 0.35),
            Color(red: 0.15, green: 0.22, blue: 0.42),
        ],
        conditionDarkColor: .white,
        fogColor: Color(red: 0.12, green: 0.1, blue: 0.18),
        fogBaseOpacity: 0.10,
        panelGradientColors: [.cyan.opacity(0.3), .blue.opacity(0.2), .clear],
        bubbleGradientColors: [.cyan.opacity(0.2), .blue.opacity(0.12)],
        sunIconColor: .yellow,
        sendButtonColor: .cyan.opacity(0.5),
        shadowColor: .cyan,
        linkColor: Color(red: 1, green: 0.75, blue: 0.2)
    )

    static let cloudy = WeatherTheme(
        textColor: .white,
        secondaryTextColor: .white.opacity(0.7),
        panelColor: .gray,
        skyColors: [
            Color(red: 0.4, green: 0.45, blue: 0.5),
            Color(red: 0.55, green: 0.58, blue: 0.6),
            Color(red: 0.68, green: 0.7, blue: 0.72),
            Color(red: 0.78, green: 0.8, blue: 0.82),
        ],
        nightSkyColors: [
            Color(red: 0.08, green: 0.08, blue: 0.12),
            Color(red: 0.12, green: 0.13, blue: 0.18),
            Color(red: 0.18, green: 0.2, blue: 0.25),
            Color(red: 0.22, green: 0.24, blue: 0.28),
        ],
        conditionDarkColor: Color(red: 0.55, green: 0.57, blue: 0.6),
        fogColor: Color(red: 0.12, green: 0.1, blue: 0.18),
        fogBaseOpacity: 0.10,
        panelGradientColors: [.gray.opacity(0.3), .gray.opacity(0.15), .clear],
        bubbleGradientColors: [.gray.opacity(0.2), .gray.opacity(0.1)],
        sunIconColor: .white.opacity(0.6),
        sendButtonColor: .gray.opacity(0.4),
        shadowColor: .gray,
        linkColor: Color(red: 1, green: 0.85, blue: 0.3)
    )

    static let drizzle = WeatherTheme(
        textColor: .white,
        secondaryTextColor: .white.opacity(0.7),
        panelColor: .teal,
        skyColors: [
            Color(red: 0.3, green: 0.33, blue: 0.38),
            Color(red: 0.42, green: 0.45, blue: 0.5),
            Color(red: 0.52, green: 0.55, blue: 0.6),
            Color(red: 0.62, green: 0.65, blue: 0.68),
        ],
        nightSkyColors: [
            Color(red: 0.05, green: 0.05, blue: 0.09),
            Color(red: 0.09, green: 0.1, blue: 0.16),
            Color(red: 0.13, green: 0.15, blue: 0.2),
            Color(red: 0.18, green: 0.2, blue: 0.26),
        ],
        conditionDarkColor: Color(red: 0.45, green: 0.48, blue: 0.52),
        fogColor: Color(red: 0.72, green: 0.75, blue: 0.78),
        fogBaseOpacity: 0.16,
        panelGradientColors: [.teal.opacity(0.25), .gray.opacity(0.15), .clear],
        bubbleGradientColors: [.teal.opacity(0.18), .gray.opacity(0.1)],
        sunIconColor: .white.opacity(0.5),
        sendButtonColor: .teal.opacity(0.45),
        shadowColor: .teal,
        linkColor: Color(red: 1, green: 0.7, blue: 0.2)
    )

    static let rainy = WeatherTheme(
        textColor: .white,
        secondaryTextColor: .white.opacity(0.7),
        panelColor: .indigo,
        skyColors: [
            Color(red: 0.18, green: 0.2, blue: 0.28),
            Color(red: 0.28, green: 0.3, blue: 0.38),
            Color(red: 0.35, green: 0.38, blue: 0.45),
            Color(red: 0.45, green: 0.5, blue: 0.55),
        ],
        nightSkyColors: [
            Color(red: 0.04, green: 0.04, blue: 0.08),
            Color(red: 0.08, green: 0.1, blue: 0.15),
            Color(red: 0.1, green: 0.12, blue: 0.2),
            Color(red: 0.15, green: 0.18, blue: 0.25),
        ],
        conditionDarkColor: Color(red: 0.25, green: 0.27, blue: 0.35),
        fogColor: Color(red: 0.28, green: 0.3, blue: 0.38),
        fogBaseOpacity: 0.06,
        panelGradientColors: [.indigo.opacity(0.3), .teal.opacity(0.2), .clear],
        bubbleGradientColors: [.indigo.opacity(0.2), .teal.opacity(0.12)],
        sunIconColor: .white.opacity(0.5),
        sendButtonColor: .indigo.opacity(0.5),
        shadowColor: .indigo,
        linkColor: Color(red: 1, green: 0.65, blue: 0.15)
    )

    static let snowy = WeatherTheme(
        textColor: .black,
        secondaryTextColor: .black.opacity(0.6),
        panelColor: .cyan,
        skyColors: [
            Color(red: 0.7, green: 0.72, blue: 0.75),
            Color(red: 0.8, green: 0.82, blue: 0.85),
            Color(red: 0.88, green: 0.9, blue: 0.92),
            Color(red: 0.95, green: 0.96, blue: 0.98),
        ],
        nightSkyColors: [
            Color(red: 0.06, green: 0.06, blue: 0.12),
            Color(red: 0.1, green: 0.1, blue: 0.2),
            Color(red: 0.15, green: 0.15, blue: 0.28),
            Color(red: 0.2, green: 0.2, blue: 0.35),
        ],
        conditionDarkColor: Color(red: 0.75, green: 0.77, blue: 0.8),
        fogColor: Color(red: 0.12, green: 0.1, blue: 0.18),
        fogBaseOpacity: 0.10,
        panelGradientColors: [.cyan.opacity(0.2), .white.opacity(0.15), .clear],
        bubbleGradientColors: [.cyan.opacity(0.15), .white.opacity(0.1)],
        sunIconColor: .white.opacity(0.6),
        sendButtonColor: .cyan.opacity(0.4),
        shadowColor: .cyan,
        linkColor: Color(red: 0.1, green: 0.3, blue: 0.7)
    )

    static let stormy = WeatherTheme(
        textColor: .white,
        secondaryTextColor: .white.opacity(0.7),
        panelColor: .indigo,
        skyColors: [
            Color(red: 0.15, green: 0.1, blue: 0.2),
            Color(red: 0.25, green: 0.22, blue: 0.3),
            Color(red: 0.35, green: 0.32, blue: 0.38),
            Color(red: 0.5, green: 0.55, blue: 0.5),
        ],
        nightSkyColors: [
            Color(red: 0.01, green: 0.01, blue: 0.03),
            Color(red: 0.04, green: 0.03, blue: 0.08),
            Color(red: 0.06, green: 0.05, blue: 0.12),
            Color(red: 0.1, green: 0.08, blue: 0.16),
        ],
        conditionDarkColor: Color(red: 0.15, green: 0.12, blue: 0.2),
        fogColor: Color(red: 0.12, green: 0.1, blue: 0.18),
        fogBaseOpacity: 0.10,
        panelGradientColors: [.indigo.opacity(0.35), .purple.opacity(0.2), .clear],
        bubbleGradientColors: [.indigo.opacity(0.25), .purple.opacity(0.15)],
        sunIconColor: .white.opacity(0.4),
        sendButtonColor: .indigo.opacity(0.5),
        shadowColor: .purple,
        linkColor: Color(red: 1, green: 0.8, blue: 0.1)
    )
}
