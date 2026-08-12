//
//  SettingsService.swift
//  TheDailyForecast
//
//  Created by Simone Procopio on 21/07/2026.
//

import Combine
import Foundation
import OSLog

struct AppConfig: Codable, Sendable {
    var city: String
    var temperatureUnit: TemperatureUnit
    var latitude: Double?
    var longitude: Double?
    var locationName: String?
    var country: String?
    var refreshInterval: TimeInterval

    static let `default` = AppConfig(
        city: "New York",
        temperatureUnit: .celsius,
        refreshInterval: 300
    )
}

class SettingsService: ObservableObject {
    static let shared = SettingsService()

    @Published var config: AppConfig {
        didSet { save() }
    }

    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "Settings")

    private let fileName = "config.json"
    private let saveQueue = DispatchQueue(label: "com.procopioos.TheDailyForecast.config-save")

    private var fileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("com.procopioos.TheDailyForecast")
        return dir.appendingPathComponent(fileName)
    }

    init() {
        config = AppConfig.default
        config = SettingsService.loadConfig(from: fileURL) ?? AppConfig.default
    }

    private static func loadConfig(from url: URL) -> AppConfig? {
        guard FileManager.default.fileExists(atPath: url.path) else {
            Self.logger.info("No config file found, using defaults")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            let config = try JSONDecoder().decode(AppConfig.self, from: data)
            Self.logger.info("Config loaded: city=\(config.city), unit=\(config.temperatureUnit.rawValue)")
            return config
        } catch {
            Self.logger.warning("Failed to load config, using defaults: \(error.localizedDescription)")
            return nil
        }
    }

    func save() {
        let url = fileURL
        let dir = url.deletingLastPathComponent()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data: Data
        do {
            data = try encoder.encode(config)
        } catch {
            Self.logger.error("Failed to encode config: \(error.localizedDescription)")
            return
        }
        saveQueue.async {
            if !FileManager.default.fileExists(atPath: dir.path) {
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                Self.logger.error("Failed to save config: \(error.localizedDescription)")
            }
        }
    }

    func updateLocation(name: String, latitude: Double, longitude: Double, country: String, locationName: String?) {
        var updated = config
        updated.city = name
        updated.latitude = latitude
        updated.longitude = longitude
        updated.country = country
        updated.locationName = locationName ?? name
        config = updated
    }

    func resetToDefaults() {
        config = AppConfig.default
    }
}
