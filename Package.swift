// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "stm32-nucleo-f446re-bare-swift",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Application", targets: ["Application"]),
    ],
    targets: [
        .target(
            name: "MemoryPrimitives",
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
                .enableExperimentalFeature("Extern"),
                .unsafeFlags(["-Xllvm", "-disable-loop-idiom-memcpy"]),
            ]
        ),
        .target(
            name: "HeapAllocator",
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
                .enableExperimentalFeature("Extern"),
            ]
        ),
        .target(
            name: "SoftInt",
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
                .enableExperimentalFeature("Extern"),
            ]
        ),
        .executableTarget(
            name: "Application",
            dependencies: ["MemoryPrimitives", "HeapAllocator", "SoftInt"],
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
                .enableExperimentalFeature("Extern"),
                .enableExperimentalFeature("Volatile"),
            ]
        ),
    ]
)
