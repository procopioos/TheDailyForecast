import SwiftUI

struct WeatherCard: View {
    var weatherData: WeatherData?
    @State private var showSettings = false
    @State private var showSunny = false
    @State private var showForecast = false
    @EnvironmentObject private var weatherService: WeatherService
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var settingsService: SettingsService
    @EnvironmentObject private var clock: ClockService

    private var condition: WeatherCondition {
        weatherData?.condition ?? .sunny
    }

    private var isDaytime: Bool {
        clock.hour >= 6 && clock.hour < 20
    }

    private var displayTemperature: String {
        guard let data = weatherData else { return "\(0)" }
        return data.formattedTemperature(unit: settingsService.config.temperatureUnit)
    }

    private var timeString: String {
        String(format: "%02d:%02d", clock.hour, clock.minute)
    }

    var body: some View {
        ZStack {
            WeatherBackground(condition: condition, isDaytime: isDaytime)
                .id("\(condition.rawValue)_\(isDaytime)")
                .transition(.asymmetric(insertion: .opacity, removal: .opacity))
                .animation(.easeInOut(duration: 0.8), value: condition)

            RainOverlay(condition: condition)

            WeatherInfo(
                timeString: timeString,
                locationName: locationService.locationName ?? "",
                country: locationService.country ?? "",
                temperature: displayTemperature,
                windSpeed: weatherData?.windSpeed,
                uvIndex: weatherData?.uvIndex,
                humidity: weatherData?.humidity,
                condition: condition
            )

            SideButtons(
                showSettings: $showSettings,
                showSunny: $showSunny,
                condition: condition
            )

            Button {
                showForecast.toggle()
                if showForecast { showSunny = false }
            } label: {
                Image(systemName: showForecast ? "chevron.down" : "chevron.up")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(condition.theme.secondaryTextColor)
                    .padding(10)
                    .background {
                        Circle().fill(.white.opacity(0.2))
                    }
            }
            .buttonStyle(.plain)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

            LocationChangeOverlay(condition: condition)
                .opacity(weatherService.isChangingLocation ? 1 : 0)

            ErrorBanner(
                message: Binding(
                    get: { weatherService.errorMessage ?? locationService.errorMessage },
                    set: { newValue in
                        if weatherService.errorMessage != nil {
                            weatherService.errorMessage = newValue
                        }
                        if locationService.errorMessage != nil {
                            locationService.errorMessage = newValue
                        }
                    }
                )
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .animation(.easeInOut(duration: 0.3), value: weatherService.isChangingLocation)
        .onAppear {
            if let timeString = weatherData?.locationTimeString {
                clock.sync(from: timeString)
            }
            clock.start()
        }
        .onChange(of: weatherData?.locationTimeString) { _, newValue in
            if let timeString = newValue {
                clock.sync(from: timeString)
            }
        }
        .onChange(of: weatherService.isChangingLocation) { _, changing in
            if changing {
                showSunny = false
                showForecast = false
            }
        }
        .onDisappear {
            clock.stop()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .overlay {
            if #available(macOS 26.0, *), showSunny {
                SunnyView(
                    weatherData: weatherData,
                    locationName: locationService.fullLocation,
                    condition: condition,
                    onDismiss: { showSunny = false }
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
                .animation(.easeOut(duration: 0.25), value: showSunny)
            }
        }
        .overlay {
            if showForecast {
                ForecastPanel(
                    weatherData: weatherData,
                    condition: condition,
                    onDismiss: { showForecast = false }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.easeOut(duration: 0.25), value: showForecast)
            }
        }
    }
}

// MARK: - Rain Overlay

private struct RainOverlay: View {
    let condition: WeatherCondition

    private var isRaining: Bool {
        condition == .rainy || condition == .stormy || condition == .drizzle
    }

    var body: some View {
        if isRaining {
            GeometryReader { geo in
                VStack {
                    Spacer()
                    LinearGradient(
                        colors: [
                            .clear,
                            condition == .stormy
                                ? Color(red: 0.06, green: 0.05, blue: 0.10).opacity(0.5)
                                : Color(red: 0.22, green: 0.25, blue: 0.32).opacity(0.35),
                            condition == .stormy
                                ? Color(red: 0.04, green: 0.03, blue: 0.07).opacity(0.7)
                                : Color(red: 0.18, green: 0.2, blue: 0.28).opacity(0.55),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: geo.size.height * 0.25)
                }
            }
            .ignoresSafeArea()
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.6), value: condition)
        }
    }
}

// MARK: - Weather Info

private struct WeatherInfo: View {
    let timeString: String
    let locationName: String
    let country: String
    let temperature: String
    let windSpeed: Double?
    let uvIndex: Double?
    let humidity: Int?
    let condition: WeatherCondition

    var body: some View {
        VStack(spacing: 0) {
            Text("The Daily Forecast")
                .font(.custom("Lastik", size: 32))
                .foregroundStyle(condition.theme.textColor)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()

            VStack(spacing: 8) {
                Text(timeString)
                    .font(.custom("JetBrainsMono-Regular", size: 16))
                    .foregroundStyle(condition.theme.secondaryTextColor)

                Text(locationName)
                    .font(.custom("InstrumentSerif-Italic", size: 48))
                    .foregroundStyle(condition.theme.textColor)

                Text(country)
                    .font(.custom("JetBrainsMono-Regular", size: 16))
                    .foregroundStyle(condition.theme.secondaryTextColor)

                Text(temperature)
                    .font(.custom("InstrumentSerif-Regular", size: 90))
                    .foregroundStyle(condition.theme.textColor)

                VStack(alignment: .leading, spacing: 6) {
                    Label("\(Int(windSpeed ?? 0)) km/h", systemImage: "wind")
                        .font(.custom("JetBrainsMono-Italic", size: 12))
                        .foregroundStyle(condition.theme.textColor)
                    Label("UV \(Int(uvIndex ?? 0))", systemImage: "sun.max.fill")
                        .font(.custom("JetBrainsMono-Italic", size: 12))
                        .foregroundStyle(condition.theme.textColor)
                    Label("\(humidity ?? 0)%", systemImage: "humidity.fill")
                        .font(.custom("JetBrainsMono-Italic", size: 12))
                        .foregroundStyle(condition.theme.textColor)
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .frame(maxWidth: .infinity)

            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Side Buttons

private struct SideButtons: View {
    @Binding var showSettings: Bool
    @Binding var showSunny: Bool
    let condition: WeatherCondition

    var body: some View {
        VStack {
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(condition.theme.secondaryTextColor)
            }
            .buttonStyle(.plain)
            .padding(.top, 32)

            Spacer()

            if #available(macOS 26.0, *) {
                Button {
                    showSunny.toggle()
                } label: {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(condition.theme.secondaryTextColor)
                        .padding(10)
                        .background {
                            Circle()
                                .fill(.white.opacity(0.2))
                        }
                }
                .buttonStyle(.plain)
                .padding(.bottom, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .padding(.trailing, 48)
    }
}

// MARK: - Location Change Overlay

private struct LocationChangeOverlay: View {
    let condition: WeatherCondition
    @State private var pulse = false

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "location.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(condition.theme.textColor)
                    .scaleEffect(pulse ? 1.15 : 0.85)
                    .animation(
                        .easeInOut(duration: 1.2).repeatForever(autoreverses: true),
                        value: pulse
                    )

                Text("I am changing your location...")
                    .font(.custom("Lastik", size: 28))
                    .foregroundStyle(condition.theme.textColor)

                Text("Stand by as the magic happens")
                    .font(.custom("JetBrainsMono-Regular", size: 14))
                    .foregroundStyle(condition.theme.secondaryTextColor)
            }
        }
        .onAppear { pulse = true }
    }
}
