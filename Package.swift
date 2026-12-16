// swift-tools-version:5.9
import PackageDescription

// This is a minimal Package.swift for IDE support only.
// The actual build uses the nested Xcode project at MacPad/MacPad/MacPad.xcodeproj
let package = Package(
    name: "MacPad",
    platforms: [.macOS(.v13)],
    products: [],
    dependencies: [],
    targets: []
)