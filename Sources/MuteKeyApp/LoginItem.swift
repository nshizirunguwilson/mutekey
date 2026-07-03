import Foundation
import ServiceManagement

/// SMAppService wrapper. Only effective when running from a real .app bundle;
/// from `swift run` registration fails harmlessly and isEnabled stays false.
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            return true
        } catch {
            NSLog("LoginItem change failed: \(error)")
            return false
        }
    }
}
