import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject private var settingsService: SettingsService

    private var isDark: Bool {
        colorScheme == .dark
    }

    @State private var searchText: String = ""
    @State private var searchResults: [CityResult] = []
    @State private var selectedCity: CityResult?
    @State private var selectedUnit: TemperatureUnit = .celsius
    @State private var searchTask: Task<Void, Never>?
    @State private var isSelecting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Settings")
                .font(.custom("InstrumentSerif-Regular", size: 20))
                .foregroundStyle(isDark ? .white : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)

            Divider()
                .background(isDark ? Color.white.opacity(0.2) : Color.black.opacity(0.1))

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("City")
                        .font(.custom("JetBrainsMono-Regular", size: 12))
                        .foregroundStyle(isDark ? .white.opacity(0.7) : .secondary)

                    ZStack(alignment: .topLeading) {
                        TextField("Search city (in English)...", text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.custom("JetBrainsMono-Regular", size: 14))
                            .foregroundStyle(isDark ? .white : .primary)
                            .padding(8)
                            .background {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.08))
                            }
                            .onChange(of: searchText) { _, newValue in
                                guard !isSelecting else {
                                    isSelecting = false
                                    return
                                }
                                onSearchTextChanged(newValue)
                            }

                        if !searchResults.isEmpty {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(searchResults) { city in
                                        Button {
                                            selectCity(city)
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(city.name)
                                                        .font(.custom("JetBrainsMono-Regular", size: 13))
                                                        .foregroundStyle(isDark ? .white : .primary)
                                                    Text(city.displayName)
                                                        .font(.custom("JetBrainsMono-Regular", size: 10))
                                                        .foregroundStyle(isDark ? .white.opacity(0.5) : .secondary)
                                                }
                                                Spacer()
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 6)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        if city.id != searchResults.last?.id {
                                            Divider()
                                                .background(isDark ? Color.white.opacity(0.1) : Color.black.opacity(0.1))
                                        }
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                            .background {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.08))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.1), lineWidth: 1)
                            }
                            .padding(.top, 34)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Temperature Unit")
                        .font(.custom("JetBrainsMono-Regular", size: 12))
                        .foregroundStyle(isDark ? .white.opacity(0.7) : .secondary)
                    Picker("", selection: $selectedUnit) {
                        ForEach(TemperatureUnit.allCases, id: \.self) { unit in
                            Text(unit.symbol).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedUnit) { _, newUnit in
                        settingsService.config.temperatureUnit = newUnit
                    }
                }
            }
            .padding(18)

            Spacer()

            HStack {
                Button {
                    settingsService.resetToDefaults()
                    isSelecting = true
                    searchText = settingsService.config.city
                    selectedCity = nil
                    selectedUnit = settingsService.config.temperatureUnit
                    searchResults = []
                    Task {
                        await WeatherService.shared.updateLocation(settingsService.config.city)
                    }
                } label: {
                    Text("Reset")
                        .font(.custom("JetBrainsMono-Regular", size: 12))
                        .foregroundStyle(isDark ? .white.opacity(0.5) : .secondary)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    applyChanges()
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(isDark ? .white.opacity(0.7) : .secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
        .frame(width: 400, height: 350)
        .onAppear {
            isSelecting = true
            searchText = settingsService.config.city
            selectedUnit = settingsService.config.temperatureUnit
        }
        .onDisappear {
            searchTask?.cancel()
        }
    }

    private func onSearchTextChanged(_ query: String) {
        searchTask?.cancel()
        selectedCity = nil

        guard query.count >= 3 else {
            searchResults = []
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            searchResults = await CitySearchService.shared.search(query: query)
        }
    }

    private func selectCity(_ city: CityResult) {
        selectedCity = city
        isSelecting = true
        searchText = city.displayName
        searchResults = []
        applyChanges()
    }

    private func applyChanges() {
        let trimmedText = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmedText.isEmpty else { return }

        if let city = selectedCity {
            settingsService.config.city = city.displayName
            settingsService.config.latitude = city.latitude
            settingsService.config.longitude = city.longitude
            settingsService.config.locationName = city.displayName
            settingsService.config.country = city.country
            Task {
                await WeatherService.shared.updateLocation(city.name, latitude: city.latitude, longitude: city.longitude, country: city.country, fullLocation: city.displayName)
            }
        } else if trimmedText != settingsService.config.city {
            settingsService.config.city = trimmedText
            settingsService.config.latitude = nil
            settingsService.config.longitude = nil
            settingsService.config.locationName = nil
            settingsService.config.country = nil
            Task {
                await WeatherService.shared.updateLocation(trimmedText)
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(MockSettingsService())
}
