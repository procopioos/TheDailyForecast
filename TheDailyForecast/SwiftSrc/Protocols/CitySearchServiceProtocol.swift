import Foundation

protocol CitySearchServiceProtocol: AnyObject {
    func search(query: String) async -> [CityResult]
    func cancelSearch()
}
