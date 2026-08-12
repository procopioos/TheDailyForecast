//
//  LocationService.swift
//  TheDailyForecast
//
//  Created by @procopioos on 21/07/2026.
//

import Combine
import CoreLocation
import Foundation
import OSLog

class LocationService: ObservableObject {
    static let shared = LocationService()

    @Published var locationName: String?
    @Published var fullLocation: String?
    @Published var country: String?
    @Published var latitude: Double?
    @Published var longitude: Double?
    @Published var errorMessage: String?

    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "LocationService")

    private let geocoder = CLGeocoder()

    init() {
        let config = SettingsService.shared.config
        if let lat = config.latitude, let lon = config.longitude {
            latitude = lat
            longitude = lon
            country = config.country ?? ""
            fullLocation = config.locationName ?? config.city
            if let loc = config.locationName {
                locationName = loc.split(separator: ",").first.map { String($0).trimmingCharacters(in: .whitespaces) } ?? loc
            } else {
                locationName = config.city.split(separator: ",").first.map { String($0).trimmingCharacters(in: .whitespaces) } ?? config.city
            }
            Self.logger.info("Location restored from config: \(lat), \(lon)")
        } else {
            Task {
                await updateLocation(config.city)
            }
        }
    }

    func updateLocation(_ name: String) async {
        do {
            let placemarks = try await geocoder.geocodeAddressString(name)
            guard let placemark = placemarks.first,
                  let coordinate = placemark.location?.coordinate else {
                await MainActor.run {
                    self.errorMessage = WeatherError.locationNotFound(query: name).errorDescription
                }
                return
            }
            await MainActor.run {
                self.latitude = coordinate.latitude
                self.longitude = coordinate.longitude
                self.locationName = placemark.locality ?? name
                self.fullLocation = name
                self.country = placemark.country ?? ""
                self.errorMessage = nil
                SettingsService.shared.updateLocation(
                    name: name,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    country: placemark.country ?? "",
                    locationName: placemark.locality ?? name
                )
            }
            Self.logger.info("Location acquired: \(coordinate.latitude), \(coordinate.longitude)")
        } catch {
            Self.logger.error("Geocoding failed: \(error.localizedDescription)")
            await MainActor.run {
                self.errorMessage = WeatherError.geocodingFailed(underlying: error).errorDescription
            }
        }
    }

    func updateLocation(name: String, latitude: Double, longitude: Double, country: String = "", fullLocation: String? = nil) async {
        await MainActor.run {
            self.latitude = latitude
            self.longitude = longitude
            self.locationName = name
            self.country = country
            self.fullLocation = fullLocation ?? name
        }
        Self.logger.info("Location set directly: \(latitude), \(longitude): \(name), \(country)")
    }
}
