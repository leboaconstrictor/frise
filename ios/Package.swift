// swift-tools-version: 6.0
// Frise native. Le cœur (FriseKit) et l'interface (FriseUI) sont un paquet Swift :
// on peut les compiler et les tester sans Xcode (`swift test`), puis l'app iOS (dossier App/)
// les importe. Projet Xcode : `xcodegen` à partir de project.yml (voir README.md).
import PackageDescription

let package = Package(
    name: "Frise",
    defaultLocalization: "fr",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "FriseKit", targets: ["FriseKit"]),
        .library(name: "FriseUI", targets: ["FriseUI"]),
    ],
    targets: [
        .target(name: "FriseKit"),
        .target(name: "FriseUI", dependencies: ["FriseKit"]),
        .testTarget(name: "FriseKitTests", dependencies: ["FriseKit"]),
        .testTarget(name: "FriseUITests", dependencies: ["FriseUI", "FriseKit"]),
    ],
    swiftLanguageModes: [.v5]
)
