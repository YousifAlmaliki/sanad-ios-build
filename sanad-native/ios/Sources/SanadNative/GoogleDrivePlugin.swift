import Foundation
import UIKit
import Capacitor
import GoogleSignIn

/**
 * iOS twin of android/.../GoogleDrivePlugin.java, same JS contract:
 *   authorize({interactive, pick, family}) -> {accessToken}   rejects "cancelled" / "needs_consent" / message
 *   clear({token})                                            forgets the signed-in account on this phone
 * Scopes: drive.appdata (hidden app folder: backups and sync) and, only for the family plan, drive.file.
 * The web app makes the Drive calls itself with the token; nothing goes through a server of ours.
 * The OAuth client id comes from Info.plist (GIDClientID); its reversed form is registered as a URL scheme there.
 */
@objc(GoogleDrivePlugin)
public class GoogleDrivePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "GoogleDrivePlugin"
    public let jsName = "GoogleDrive"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "authorize", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "clear", returnType: CAPPluginReturnPromise)
    ]

    private static let appdata = "https://www.googleapis.com/auth/drive.appdata"
    private static let file = "https://www.googleapis.com/auth/drive.file"

    public override func load() {
        if let id = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String, !id.isEmpty {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: id)
        }
        // Google's sign-in page returns to the app through its URL scheme; Capacitor forwards opened URLs here
        NotificationCenter.default.addObserver(self, selector: #selector(openURL(_:)), name: .capacitorOpenURL, object: nil)
    }

    @objc private func openURL(_ note: Notification) {
        guard let info = note.object as? [String: Any], let url = info["url"] as? URL else { return }
        _ = GIDSignIn.sharedInstance.handle(url)
    }

    @objc func authorize(_ call: CAPPluginCall) {
        let interactive = call.getBool("interactive", true)
        let pick = call.getBool("pick", false)
        var scopes = [GoogleDrivePlugin.appdata]
        if call.getBool("family", false) { scopes.append(GoogleDrivePlugin.file) }

        DispatchQueue.main.async {
            guard GIDSignIn.sharedInstance.configuration != nil else { call.reject("not_configured"); return }
            // after an unlink the user may be switching accounts: forget the old one so Google shows its account picker
            if pick && interactive { GIDSignIn.sharedInstance.signOut() }

            let withUser: (GIDGoogleUser) -> Void = { user in
                let granted = Set(user.grantedScopes ?? [])
                let missing = scopes.filter { !granted.contains($0) }
                if missing.isEmpty { self.resolveToken(user, call); return }
                guard interactive, let vc = self.bridge?.viewController else { call.reject("needs_consent"); return }
                user.addScopes(missing, presenting: vc) { result, error in
                    if let error = error { call.reject(GoogleDrivePlugin.reason(error)); return }
                    guard let user = result?.user else { call.reject("needs_consent"); return }
                    self.resolveToken(user, call)
                }
            }

            if let user = GIDSignIn.sharedInstance.currentUser { withUser(user); return }
            GIDSignIn.sharedInstance.restorePreviousSignIn { user, _ in
                if let user = user { withUser(user); return }
                guard interactive, let vc = self.bridge?.viewController else { call.reject("needs_consent"); return }
                GIDSignIn.sharedInstance.signIn(withPresenting: vc, hint: nil, additionalScopes: scopes) { result, error in
                    if let error = error { call.reject(GoogleDrivePlugin.reason(error)); return }
                    guard let user = result?.user else { call.reject("no_user"); return }
                    withUser(user)
                }
            }
        }
    }

    /** The JS side revokes the grant at Google first; this drops the account on the phone so relinking asks again. */
    @objc func clear(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            GIDSignIn.sharedInstance.signOut()
            call.resolve()
        }
    }

    private func resolveToken(_ user: GIDGoogleUser, _ call: CAPPluginCall) {
        user.refreshTokensIfNeeded { user, error in
            guard error == nil, let token = user?.accessToken.tokenString else { call.reject("no_token"); return }
            call.resolve(["accessToken": token])
        }
    }

    private static func reason(_ error: Error) -> String {
        let e = error as NSError
        if e.domain == kGIDSignInErrorDomain && e.code == GIDSignInError.canceled.rawValue { return "cancelled" }
        return e.localizedDescription
    }
}
