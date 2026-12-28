// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SoftwareContent",
    defaultLocalization: "ja",
    // テストを Mac でも実行できるよう macOS も対象にする
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "SoftwareContent", targets: ["SoftwareContent"]),
    ],
    dependencies: [
        .package(path: "../KnowledgeKit"),
    ],
    targets: [
        .target(
            name: "SoftwareContent",
            dependencies: [
                .product(name: "KnowledgeCore", package: "KnowledgeKit"),
                .product(name: "KnowledgeUI", package: "KnowledgeKit"),
            ],
            resources: [.copy("catalog.json5"), .copy("Articles"), .copy("Scenes")]
        ),
        .testTarget(name: "SoftwareContentTests", dependencies: ["SoftwareContent"]),
    ]
)
