// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KnowledgeKit",
    defaultLocalization: "ja",
    // テストを Mac でも実行できるよう macOS も対象にする
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "KnowledgeCore", targets: ["KnowledgeCore"]),
        .library(name: "KnowledgeUI", targets: ["KnowledgeUI"]),
    ],
    targets: [
        .target(name: "KnowledgeCore"),
        .target(name: "KnowledgeUI", dependencies: ["KnowledgeCore"]),
        .testTarget(name: "KnowledgeCoreTests", dependencies: ["KnowledgeCore"]),
        .testTarget(name: "KnowledgeUITests", dependencies: ["KnowledgeUI"]),
    ]
)
