// swift-tools-version:6.1

import PackageDescription

let package = Package(
    name: "LayerGps",
    platforms: [
        .iOS(.v14),
        .macOS(.v12),
    ],
    products: [
        .library(
            name: "LayerGps",
            targets: ["LayerGps"]
        ),
        .library(
            name: "LayerGpsSharedModule",
            targets: ["LayerGpsSharedModule"]
        ),
        .library(
            name: "LayerGpsSharedModuleCpp",
            targets: ["LayerGpsSharedModuleCpp"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/openmobilemaps/maps-core", .upToNextMajor(from: "5.0.0")),
        .package(url: "https://github.com/UbiqueInnovation/ubkit-ios", .upToNextMajor(from: "2.0.0")),
    ],
    targets: [
        .target(
            name: "LayerGps",
            dependencies: [
                .product(name: "MapCore", package: "maps-core"),
                .product(name: "UBLocation", package: "ubkit-ios", condition: .when(platforms: [.iOS, .macCatalyst])),
                "LayerGpsSharedModule",
            ],
            path: "ios",
            exclude: ["README.md"],
            resources: [
                .process("Resources/Assets.xcassets"),
                // Raw images also work with swift build, which does not compile asset catalogs.
                .copy("Resources/Assets.xcassets/ic_gps_point.imageset/ic_gps_point.png"),
                .copy("Resources/Assets.xcassets/ic_gps_direction.imageset/ic_gps_direction.png"),
            ]
        ),
        .target(
            name: "LayerGpsSharedModule",
            dependencies: [
                "LayerGpsSharedModuleCpp",
                .product(name: "MapCoreSharedModule", package: "maps-core"),
            ],
            path: "bridging/ios",
            publicHeadersPath: ""
        ),
        .target(
            name: "LayerGpsSharedModuleCpp",
            dependencies: [
                .product(name: "MapCoreSharedModuleCpp", package: "maps-core")
            ],
            path: "shared",
            sources: ["src"],
            publicHeadersPath: "public",
            cxxSettings: [
                .headerSearchPath("public"),
                .headerSearchPath("src"),
                .headerSearchPath("src/gps"),
                .define("DEBUG", to: "1", .when(configuration: .debug)),
                .define("NDEBUG", to: "1", .when(configuration: .release)),
            ]
        ),
    ],
    cxxLanguageStandard: .cxx2b
)
