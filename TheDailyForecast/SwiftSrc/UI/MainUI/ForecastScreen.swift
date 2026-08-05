import SwiftUI

private enum ForecastTab: String, CaseIterable {
    case hourly = "Hourly"
    case weekly = "7 Days"
}

struct ForecastScreen: View {
    let weatherData: WeatherData?
    let locationName: String
    var onBack: () -> Void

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
            backPill
                .padding(.top, 16)

            VStack(spacing: 4) {
                Text("Forecast")
                    .font(.custom("Lastik", size: 16))
                    .foregroundStyle(.secondary)

                Text(locationName)
                    .font(.custom("InstrumentSerif-Italic", size: 32))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .padding(.top, 10)

            Picker("", selection: $tab) {
                ForEach(ForecastTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .padding(.top, 14)

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10)
                .fill(Color(nsColor: .windowBackgroundColor))
        }
    }

    // MARK: - Back

    private var backPill: some View {
        Button {
            onBack()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 12, weight: .semibold))
                Text("Back")
                    .font(.custom("JetBrainsMono-Regular", size: 12))
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background {
                Capsule().fill(Color.primary.opacity(0.06))
            }
            .overlay {
                Capsule().stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
            }
        }
        .buttonStyle(.plain)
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
                                unit: unit
                            )
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 24)
                }
            }
        }
    }

    private var weeklyContent: some View {
        Group {
            if dailyEntries.isEmpty {
                emptyState("No weekly forecast available")
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(dailyEntries.enumerated()), id: \.element.id) { index, entry in
                        DayRow(
                            entry: entry,
                            dayLabel: dayLabel(for: entry.date, isToday: index == 0),
                            unit: unit
                        )
                    }
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 18)
            }
        }
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.custom("JetBrainsMono-Regular", size: 12))
            .foregroundStyle(.secondary)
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

    var body: some View {
        VStack(spacing: 10) {
            Text(isNow ? "Now" : String(format: "%02d:00", entry.hour))
                .font(.custom("JetBrainsMono-Regular", size: 12))
                .foregroundStyle(isNow ? .primary : .secondary)

            Image(systemName: entry.condition.systemImage)
                .font(.system(size: 22))
                .foregroundStyle(.primary)

            if let precipitation = entry.precipitationProbability, precipitation > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 8))
                    Text("\(precipitation)%")
                        .font(.custom("JetBrainsMono-Regular", size: 10))
                }
                .foregroundStyle(.secondary)
            } else {
                Color.clear.frame(height: 12)
            }

            Text(entry.formattedTemperature(unit: unit))
                .font(.custom("JetBrainsMono-Regular", size: 15))
                .foregroundStyle(.primary)
        }
        .frame(width: 78, height: 132)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.primary.opacity(isNow ? 0.10 : 0.05))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(isNow ? 0.12 : 0.06), lineWidth: 0.5)
        }
    }
}

// MARK: - Weekly Row

private struct DayRow: View {
    let entry: DailyForecastEntry
    let dayLabel: String
    let unit: TemperatureUnit

    var body: some View {
        HStack(spacing: 14) {
            Text(dayLabel)
                .font(.custom("JetBrainsMono-Regular", size: 14))
                .foregroundStyle(.primary)
                .frame(width: 70, alignment: .leading)

            Image(systemName: entry.condition.systemImage)
                .font(.system(size: 18))
                .foregroundStyle(.primary)
                .frame(width: 26)

            Text(entry.condition.name)
                .font(.custom("JetBrainsMono-Regular", size: 12))
                .foregroundStyle(.secondary)

            Spacer()

            Text("\(Int(entry.temperatureMin))°")
                .font(.custom("JetBrainsMono-Regular", size: 13))
                .foregroundStyle(.secondary)

            Text("\(Int(entry.temperatureMax))°")
                .font(.custom("JetBrainsMono-Regular", size: 15))
                .foregroundStyle(.primary)
                .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(0.04))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.5)
        }
    }
}

#Preview {
    ForecastScreen(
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
        locationName: "Catania",
        onBack: {}
    )
    .environmentObject(MockSettingsService())
}
