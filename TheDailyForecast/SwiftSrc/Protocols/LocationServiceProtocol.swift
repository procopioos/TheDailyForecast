import Foundation

protocol LocationServiceProtocol: AnyObject {
    var locationName: String? { get }
    var fullLocation: String? { get }
    var country: String? { get }
    var latitude: Double? { get }
    var longitude: Double? { get }
    func updateLocation(_ name: String) async
    func updateLocation(name: String, latitude: Double, longitude: Double, country: String, fullLocation: String?) async
}
