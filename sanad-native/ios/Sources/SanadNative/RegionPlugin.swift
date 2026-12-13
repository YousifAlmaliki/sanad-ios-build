import Foundation
import Capacitor

/**
 * iOS twin of android/.../RegionPlugin.java: tells the web app which country the phone is in, so a first launch opens on
 * the user's own country and currency. iOS has hidden the SIM country from apps since 16.4 (CTCarrier returns "--"), so
 * sim/network stay empty and the app falls back to the time zone, then the phone's region setting. No permission needed.
 */
@objc(RegionPlugin)
public class RegionPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "RegionPlugin"
    public let jsName = "Region"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "get", returnType: CAPPluginReturnPromise)
    ]

    // iOS has no public "time zone -> country" lookup. shortcut: the zones of the countries Sanad targets first;
    // anywhere else falls through to the region setting. Upgrade by bundling zone1970.tab if that proves too thin.
    private static let zoneCountry: [String: String] = [
        "Asia/Baghdad": "IQ", "Asia/Riyadh": "SA", "Asia/Dubai": "AE", "Asia/Kuwait": "KW", "Asia/Qatar": "QA",
        "Asia/Bahrain": "BH", "Asia/Muscat": "OM", "Asia/Amman": "JO", "Asia/Damascus": "SY", "Asia/Beirut": "LB",
        "Asia/Aden": "YE", "Asia/Gaza": "PS", "Asia/Hebron": "PS", "Africa/Cairo": "EG", "Africa/Khartoum": "SD",
        "Africa/Tripoli": "LY", "Africa/Tunis": "TN", "Africa/Algiers": "DZ", "Africa/Casablanca": "MA",
        "Africa/Nouakchott": "MR", "Africa/Mogadishu": "SO", "Africa/Djibouti": "DJ", "Asia/Tehran": "IR",
        "Europe/Istanbul": "TR", "Asia/Kabul": "AF", "Asia/Karachi": "PK", "Asia/Kolkata": "IN", "Asia/Calcutta": "IN",
        "Asia/Dhaka": "BD", "Asia/Jakarta": "ID", "Asia/Makassar": "ID", "Asia/Jayapura": "ID"
    ]

    @objc func get(_ call: CAPPluginCall) {
        call.resolve([
            "sim": "",
            "network": "",
            "tz": RegionPlugin.zoneCountry[TimeZone.current.identifier] ?? "",
            "locale": Locale.current.region?.identifier.uppercased() ?? ""
        ])
    }
}
