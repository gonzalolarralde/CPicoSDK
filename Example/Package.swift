// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Example",
    products: [
        .library(name: "Example", type: .static, targets: ["Example"]),
    ],
    dependencies: [
        .package(
            name: "CPicoSDK",
            path: "..",
            traits: [
                .init(name: "BootStage2_W25Q080"),
                .init(name: "StdIO_Automatic"),
                .init(name: "CPUMetrics"),

                // Select one platform and its board.
                .init(name: "Platform_RP2350"),

                .init(name: "Board_pico2"),
                // .init(name: "Board_pico2_w"),
                // .init(name: "Board_pimoroni_pico_plus2_rp2350"),
                // .init(name: "Board_pimoroni_pico_plus2_w_rp2350"),

                // For RP2040, replace Platform_RP2350 with Platform_RP2040:
                // .init(name: "Board_pico"),
                // .init(name: "Board_pico_w"),
            ]
        ),
    ],
    targets: [
        .target(
            name: "Example",
            dependencies: [
                .product(name: "CPicoSDK", package: "CPicoSDK"),
                .product(name: "CPicoConcurrency", package: "CPicoSDK"),
                .product(name: "PSRAM", package: "CPicoSDK"), // Optional, only needed if using PSRAM.
            ],
            plugins: [
                .plugin(name: "PIOASM", package: "CPicoSDK"),
                .plugin(name: "AssetCompiler", package: "CPicoSDK"),
            ]
        ),
    ]
)
