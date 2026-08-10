import Foundation

/// Reverse geocoding: turns a coordinate into a human-readable place name.
enum GeocodingService {
    /// Returns a place name, "Open water" when the position resolves to
    /// nothing nameable, or nil when every source is unreachable (so the
    /// caller can keep showing the previous name).
    static func placeName(latitude: Double, longitude: Double) async -> String? {
        if let name = await fromNominatim(latitude: latitude, longitude: longitude) {
            return name
        }
        return await fromBigDataCloud(latitude: latitude, longitude: longitude)
    }

    /// OpenStreetMap Nominatim reverse geocoding — precise on/near land.
    private static func fromNominatim(latitude: Double, longitude: Double) async -> String? {
        struct Response: Decodable {
            struct Address: Decodable {
                let village: String?
                let town: String?
                let city: String?
                let municipality: String?
                let county: String?
                let state: String?
                let country: String?
            }
            let address: Address?
            let error: String?
        }
        let url = URL(
            string: "https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=\(latitude)&lon=\(longitude)&zoom=14&accept-language=en"
        )!
        guard
            let response: Response = await HTTP.fetchJSON(from: url, timeout: 6),
            response.error == nil,
            let address = response.address
        else { return nil }
        return joinedUnique([
            address.village ?? address.town ?? address.city ?? address.municipality,
            address.state ?? address.county,
            address.country,
        ])
    }

    /// BigDataCloud reverse geocoding — keyless, and unlike Nominatim it also
    /// names open-water areas (seas and oceans), which matters on a boat.
    /// Reachable-but-nameless resolves to "Open water".
    private static func fromBigDataCloud(latitude: Double, longitude: Double) async -> String? {
        struct Response: Decodable {
            let locality: String?
            let city: String?
            let principalSubdivision: String?
            let countryName: String?
        }
        let url = URL(
            string: "https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=\(latitude)&longitude=\(longitude)&localityLanguage=en"
        )!
        guard let response: Response = await HTTP.fetchJSON(from: url, timeout: 6) else {
            return nil
        }
        let name = joinedUnique([
            response.locality.flatMap { $0.isEmpty ? nil : $0 } ?? response.city,
            response.principalSubdivision,
            response.countryName,
        ])
        return name ?? "Open water"
    }

    private static func joinedUnique(_ parts: [String?]) -> String? {
        var unique: [String] = []
        for part in parts.compactMap({ $0 }) where !part.isEmpty && !unique.contains(part) {
            unique.append(part)
        }
        return unique.isEmpty ? nil : unique.joined(separator: ", ")
    }
}
