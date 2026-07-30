import SwiftUI

struct WeatherCard: View {
    var weatherData: WeatherData?
    @State private var showSettings = false
    @State private var showSunny = false
    @State private var clockTimer: Timer?
    @State private var displayHour: Int = 12
    @State private var displayMinute: Int = 0
    @ObservedObject private var weatherService = WeatherService.shared
    @ObservedObject private var locationService = LocationService.shared
    @ObservedObject private var settingMan = SettingMan.shared

    private var condition: WeatherCondition {
        weatherData?.condition ?? .sunny
    }

    private var isDaytime: Bool {
        displayHour >= 6 && displayHour < 20
    }

    private var displayTemperature: String {
        guard let temp = weatherData?.temperature else { return "\(0)" }
        switch settingMan.config.temperatureUnit {
        case .celsius: return "\(Int(temp))°C"
        case .fahrenheit: return "\(Int(temp * 9 / 5 + 32))°F"
        }
    }

    private var tempUnitSymbol: String {
        settingMan.config.temperatureUnit.symbol
    }

    private var timeString: String {
        String(format: "%02d:%02d", displayHour, displayMinute)
    }

    var body: some View {
        let isRaining = condition == .rainy || condition == .stormy

        ZStack {
            WeatherBackground(condition: condition, isDaytime: isDaytime)
                .id("\(condition.rawValue)_\(isDaytime)")
                .transition(
                    .asymmetric(
                        insertion: .opacity,
                        removal: .opacity
                    )
                )
                .animation(.easeInOut(duration: 0.8), value: condition)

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

            VStack(spacing: 0) {
                Text("The Daily Forecast")
                    .font(.custom("Lastik", size: 32))
                    .foregroundStyle(condition.textColor)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Spacer()

                VStack(spacing: 8) {
                    Text(timeString)
                        .font(.custom("JetBrainsMono-Regular", size: 16))
                        .foregroundStyle(condition.secondaryTextColor)

                    Text(locationService.locationName ?? "")
                        .font(.custom("InstrumentSerif-Italic", size: 48))
                        .foregroundStyle(condition.textColor)

                    Text(locationService.country ?? "")
                        .font(.custom("JetBrainsMono-Regular", size: 16))
                        .foregroundStyle(condition.secondaryTextColor)

                    Text("\(displayTemperature)")
                        .font(.custom("InstrumentSerif-Regular", size: 90))
                        .foregroundStyle(condition.textColor)

                    VStack(alignment: .leading, spacing: 6) {
                        Label("\(Int(weatherData?.windSpeed ?? 0)) km/h", systemImage: "wind")
                            .font(.custom("JetBrainsMono-Italic", size: 12))
                            .foregroundStyle(condition.textColor)
                        Label("UV \(Int(weatherData?.uvIndex ?? 0))", systemImage: "sun.max.fill")
                            .font(.custom("JetBrainsMono-Italic", size: 12))
                            .foregroundStyle(condition.textColor)
                        Label("\(weatherData?.humidity ?? 0)%", systemImage: "humidity.fill")
                            .font(.custom("JetBrainsMono-Italic", size: 12))
                            .foregroundStyle(condition.textColor)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(condition.secondaryTextColor)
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
                            .foregroundStyle(condition.secondaryTextColor)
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

            LocationChangeOverlay(condition: condition)
                .opacity(weatherService.isChangingLocation ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.3), value: weatherService.isChangingLocation)
        .onAppear {
            syncLocationTime()
            clockTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
                incrementClock()
            }
        }
        .onChange(of: weatherData?.locationTimeString) { _, _ in
            syncLocationTime()
        }
        .onDisappear {
            clockTimer?.invalidate()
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
    }

    private func syncLocationTime() {
        guard let timeString = weatherData?.locationTimeString else { return }
        let parts = timeString.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return }
        displayHour = h
        displayMinute = m
    }

    private func incrementClock() {
        displayMinute += 1
        if displayMinute >= 60 {
            displayMinute = 0
            displayHour = (displayHour + 1) % 24
        }
    }
}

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
                    .foregroundStyle(condition.textColor)
                    .scaleEffect(pulse ? 1.15 : 0.85)
                    .animation(
                        .easeInOut(duration: 1.2).repeatForever(autoreverses: true),
                        value: pulse
                    )

                Text("I am changing your location...")
                    .font(.custom("Lastik", size: 28))
                    .foregroundStyle(condition.textColor)

                Text("Stand by as the magic happens")
                    .font(.custom("JetBrainsMono-Regular", size: 14))
                    .foregroundStyle(condition.secondaryTextColor)
            }
        }
        .onAppear { pulse = true }
    }
}
