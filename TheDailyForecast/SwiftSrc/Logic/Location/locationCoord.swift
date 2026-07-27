//
//  locationCoord.swift
//  TheDailyForecast
//
//  Created by @procopioos on 21/07/2026.
//

import Combine
import CoreLocation
import Foundation

class LocationService: ObservableObject {
    static let shared = LocationService()

    @Published var locationName: String?
    @Published var fullLocation: String?
    @Published var country: String?
    @Published var latitude: Double?
    @Published var longitude: Double?

    private let geocoder = CLGeocoder()

    init() {
        let config = SettingMan.shared.config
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
            print("Location restored from config! \(lat), \(lon): \(locationName ?? ""), \(country ?? "")")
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
                  let coordinate = placemark.location?.coordinate else { return }
            await MainActor.run {
                self.latitude = coordinate.latitude
                self.longitude = coordinate.longitude
                self.locationName = placemark.locality ?? name
                self.fullLocation = name
                self.country = placemark.country ?? ""
            }
            print("Location acquired! \(latitude ?? 0), \(longitude ?? 0): \(locationName ?? ""), \(country ?? "")")
        } catch {
            print("Geocoding failed: \(error.localizedDescription)")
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
        print("Location set directly! \(latitude), \(longitude): \(name), \(country)")
    }
}
