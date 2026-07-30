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
        let dir = fileURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(config)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            Self.logger.error("Failed to save config: \(error.localizedDescription)")
        }
    }

    func resetToDefaults() {
        config = AppConfig.default
    }
}

extension SettingsService: SettingsServiceProtocol {}
