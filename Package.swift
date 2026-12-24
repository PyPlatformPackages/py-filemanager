// swift-tools-version: 6.2
import PackageDescription
import Foundation

let local = false   // true: build against a local PySwiftKit checkout
nonisolated(unsafe) let swiftMode: SwiftLanguageMode = .v5

let env = ProcessInfo.processInfo.environment

let pipMode   = env["PIP_MODE"] == "1"

let PySwiftKitDep: Package.Dependency = if local {
    .package(path: "/Volumes/CodeSSD/dev_projects/pyswiftkit/PySwiftKit")
} else {
    .package(
        url: "https://github.com/py-swift/PySwiftKit",
        .upToNextMajor(from: .init(0, 0, 0))
    )
}

let package = Package(
    name: "py-filemanager",
    platforms: [.macOS(.v13), .iOS(.v13)],
    products: [
        .py_library(name: "py_filemanager", target: "PyFilemanager")
    ],
    dependencies: [PySwiftKitDep],
    targets: [
        .py_target(name: "PyFilemanager")
    ]
)

extension Product {
    static func py_library(name: String, target: String) -> Product {
        .library(name: name, type: .dynamic, targets: [target])
    }
}

extension Target {
    static let psk_deps: [Dependency] = [
        .product(name: pipMode ? "PySwiftKit" : "PySwiftKitStatic", package: "PySwiftKit"),
    ]

    static func py_target(name: String, dependencies: [Target.Dependency] = [], swift_mode: SwiftLanguageMode? = nil) -> Target {
        return .target(
            name: name,
            dependencies: psk_deps + dependencies,
            swiftSettings: [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self)]
        )
    }
}
