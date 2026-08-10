import Foundation

struct OceanZone {
    let name: String
    let commonName: String
    let range: String
}

enum OceanZones {
    private static let byMaxDepth: [(maxDepth: Double, zone: OceanZone)] = [
        (200, OceanZone(name: "Epipelagic", commonName: "Sunlight zone", range: "0 – 200 m")),
        (1_000, OceanZone(name: "Mesopelagic", commonName: "Twilight zone", range: "200 – 1,000 m")),
        (4_000, OceanZone(name: "Bathypelagic", commonName: "Midnight zone", range: "1,000 – 4,000 m")),
        (6_000, OceanZone(name: "Abyssopelagic", commonName: "Abyssal zone", range: "4,000 – 6,000 m")),
        (.infinity, OceanZone(name: "Hadalpelagic", commonName: "Hadal zone", range: "6,000 – 11,000 m")),
    ]

    /// The deepest (max) pelagic zone reached by a water column of the given
    /// seafloor depth, or nil when the point is at/above sea level.
    static func maxZone(forDepth depthMeters: Double) -> OceanZone? {
        guard depthMeters > 0 else { return nil }
        return byMaxDepth.first { depthMeters <= $0.maxDepth }?.zone
    }
}
