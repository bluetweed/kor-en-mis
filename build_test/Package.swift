// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "TypoFixer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "TypoFixer", targets: ["TypoFixer"])
    ],
    targets: [
        .executableTarget(
            name: "TypoFixer",
            dependencies: []
        ),
        .testTarget(
            name: "TypoFixerTests",
            dependencies: ["TypoFixer"]
        )
    ]
)
