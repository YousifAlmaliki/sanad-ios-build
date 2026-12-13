// swift-tools-version: 5.9
import PackageDescription

// Sanad's iOS plugins. `npx cap sync ios` links this package into ios/App/CapApp-SPM automatically.
let package = Package(
    name: "SanadNative",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "SanadNative", targets: ["SanadNative"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0"),
        .package(url: "https://github.com/google/GoogleSignIn-iOS.git", from: "8.0.0")
    ],
    targets: [
        .target(
            name: "SanadNative",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor"),
                .product(name: "GoogleSignIn", package: "GoogleSignIn-iOS")
            ],
            path: "ios/Sources/SanadNative")
    ]
)
