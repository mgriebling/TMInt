// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "TMInt",
	platforms: [
		.iOS(.v17),
		.macOS(.v14),
		.tvOS(.v17),
		.watchOS(.v10),
		.visionOS(.v1)
	],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "TMInt",
            targets: ["TMInt"]
        ),
    ],
	dependencies: [
		// not sure why this needs to be local but it does not like the github repository
		// .package(path: "../libtommath")
		.package(url: "https://github.com/mgriebling/libtommath.git", branch: "develop")
	],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "TMInt",
			dependencies: [
				.product(name: "libtommath", package: "libtommath")
			],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
        .testTarget(
            name: "TMIntTests",
            dependencies: ["TMInt"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
    ]
)
