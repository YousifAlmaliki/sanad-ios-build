import Foundation
import Security
import Capacitor

/**
 * iOS twin of android/.../DevicePlugin.java (ANDROID_ID): a stable id the activation codes are bound to.
 * It lives in the Keychain, which iOS keeps across an uninstall and reinstall (identifierForVendor does not once every
 * app of the vendor is gone), so a code the user bought keeps working. Never leaves the phone except hashed, in JS.
 */
@objc(DevicePlugin)
public class DevicePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "DevicePlugin"
    public let jsName = "SanadDevice"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "id", returnType: CAPPluginReturnPromise)
    ]

    @objc func id(_ call: CAPPluginCall) {
        call.resolve(["id": DevicePlugin.stableId()])
    }

    private static func stableId() -> String {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: "sanad",
                                   kSecAttrAccount as String: "device"]
        var query = base
        query[kSecReturnData as String] = true
        var out: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
           let data = out as? Data, let id = String(data: data, encoding: .utf8), !id.isEmpty {
            return id
        }
        let id = UUID().uuidString
        var add = base
        add[kSecValueData as String] = Data(id.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
        return id
    }
}
