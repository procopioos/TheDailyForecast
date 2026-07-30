import Foundation

protocol SettingsServiceProtocol: AnyObject {
    var config: AppConfig { get set }
    func resetToDefaults()
}
