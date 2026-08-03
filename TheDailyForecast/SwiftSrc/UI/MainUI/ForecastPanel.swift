import SwiftUI

private enum ForecastTab: String, CaseIterable {
    case hourly = "Hourly"
    case weekly = "7 Days"
}

struct ForecastPanel: View {
    let weatherData: WeatherData?
    let condition: WeatherCondition
    var onDismiss: () -> Void

    @EnvironmentObject private var settingsService: SettingsService
    @State private var tab: ForecastTab = .hourly

    private var unit: TemperatureUnit {
        settingsService.config.temperatureUnit
    }

    private var hourlyEntries: [HourlyForecastEntry] {
        weatherData?.hourlyForecast ?? []
    }

    private var dailyEntries: [DailyForecastEntry] {
        weatherData?.dailyForecast ?? []
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 0) {
                header
                Divider().background(.white.opacity(0.15))
                content
            }
            .frame(maxWidth: .infinity)
            .frame(height: 290)
            .background { glassBackground }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            .shadow(color: condition.theme.shadowColor.opacity(0.3), radius: 20, x: 0, y: 8)
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
    }

    // MARK: - Glass Background

    private var glassBackground: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: condition.theme.panelGradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .opacity(0.35)

            Rectangle()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.15), .clear, condition.theme.panelColor.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Text("Forecast")
                .font(.custom("Lastik", size: 18))
                .foregroundStyle(condition.theme.textColor)

            Spacer()

            Picker("", selection: $tab) {
                ForEach(ForecastTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 180)

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(condition.theme.secondaryTextColor)
                    .padding(6)
                    .background {
                        Circle().fill(.white.opacity(0.12))
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .hourly:
            hourlyContent
        case .weekly:
            weeklyContent
        }
    }

    private var hourlyContent: some View {
        Group {
            if hourlyEntries.isEmpty {
                emptyState("No hourly forecast available")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 14) {
                        ForEach(Array(hourlyEntries.enumerated()), id: \.element.id) { index, entry in
                            HourCell(
                                entry: entry,
                                isNow: index == 0,
                                unit: unit,
                                condition: condition
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                }
            }
        }
    }

    private var weeklyContent: some View {
        Group {
            if dailyEntries.isEmpty {
                emptyState("No weekly forecast available")
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 8) {
                        ForEach(Array(dailyEntries.enumerated()), id: \.element.id) { index, entry in
                            DayRow(
                                entry: entry,
                                dayLabel: dayLabel(for: entry.date, isToday: index == 0),
                                unit: unit,
                                condition: condition
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                }
            }
        }
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.custom("JetBrainsMono-Regular", size: 12))
            .foregroundStyle(condition.theme.secondaryTextColor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func dayLabel(for dateString: String, isToday: Bool) -> String {
        if isToday { return "Today" }

        let offset = weatherData?.utcOffsetSeconds ?? 0
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(secondsFromGMT: offset)

        guard let date = formatter.date(from: dateString) else { return dateString }

        let weekdayFormatter = DateFormatter()
        weekdayFormatter.dateFormat = "EEEE"
        weekdayFormatter.timeZone = formatter.timeZone
        return weekdayFormatter.string(from: date)
    }
}

// MARK: - Hourly Cell

private struct HourCell: View {
    let entry: HourlyForecastEntry
    let isNow: Bool
    let unit: TemperatureUnit
    let condition: WeatherCondition

    var body: some View {
        VStack(spacing: 10) {
            Text(isNow ? "Now" : String(format: "%02d:00", entry.hour))
                .font(.custom("JetBrainsMono-Regular", size: 12))
                .foregroundStyle(isNow ? condition.theme.textColor : condition.theme.secondaryTextColor)

            Image(systemName: entry.condition.systemImage)
                .font(.system(size: 18))
                .foregroundStyle(condition.theme.textColor)

            Text(entry.formattedTemperature(unit: unit))
                .font(.custom("JetBrainsMono-Regular", size: 14))
                .foregroundStyle(condition.theme.textColor)
        }
        .frame(width: 66, height: 112)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(.white.opacity(isNow ? 0.14 : 0.06))
        }
    }
}

// MARK: - Weekly Row

private struct DayRow: View {
    let entry: DailyForecastEntry
    let dayLabel: String
    let unit: TemperatureUnit
    let condition: WeatherCondition

    var body: some View {
        HStack(spacing: 12) {
            Text(dayLabel)
                .font(.custom("JetBrainsMono-Regular", size: 14))
                .foregroundStyle(condition.theme.textColor)
                .frame(width: 60, alignment: .leading)

            Image(systemName: entry.condition.systemImage)
                .font(.system(size: 16))
                .foregroundStyle(condition.theme.textColor)
                .frame(width: 24)

            Text(entry.condition.name)
                .font(.custom("JetBrainsMono-Regular", size: 12))
                .foregroundStyle(condition.theme.secondaryTextColor)

            Spacer()

            Text(entry.formattedTemperature(unit: unit))
                .font(.custom("JetBrainsMono-Regular", size: 14))
                .foregroundStyle(condition.theme.textColor)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(.white.opacity(0.05))
        }
    }
}

#Preview {
    ForecastPanel(
        weatherData: WeatherData(
            temperature: 22,
            humidity: 65,
            windSpeed: 12,
            uvIndex: 6,
            condition: .sunny,
            locationTimeString: "14:00",
            locationHour: 14,
            utcOffsetSeconds: 0,
            hourlyForecast: [],
            dailyForecast: []
        ),
        condition: .sunny,
        onDismiss: {}
    )
    .environmentObject(MockSettingsService())
}
