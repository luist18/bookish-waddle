import Foundation

struct DepthInfo: Equatable {
    /// Elevation in meters relative to sea level (negative = below sea level).
    let elevation: Double
    let source: String
    let resolution: String
}

/// Looks up the seafloor elevation at a coordinate from the most precise
/// open bathymetry available, in order: EMODnet (Europe), then GEBCO.
enum BathymetryService {
    static func depth(latitude: Double, longitude: Double) async -> DepthInfo? {
        if let result = await fromEmodnet(latitude: latitude, longitude: longitude) {
            return result
        }
        return await fromGebco(latitude: latitude, longitude: longitude)
    }

    /// EMODnet Bathymetry (European waters, ~115 m grid — the most precise
    /// open bathymetry available for Europe). Outside its coverage the API
    /// returns null values.
    private static func fromEmodnet(latitude: Double, longitude: Double) async -> DepthInfo? {
        struct Response: Decodable {
            let avg: Double?
        }
        let url = URL(
            string: "https://rest.emodnet-bathymetry.eu/depth_sample?geom=POINT(\(longitude)%20\(latitude))"
        )!
        guard
            let response: Response = await HTTP.fetchJSON(from: url, timeout: 6),
            let elevation = response.avg,
            elevation.isFinite
        else { return nil }
        return DepthInfo(elevation: elevation, source: "EMODnet Bathymetry", resolution: "≈115 m grid")
    }

    /// GEBCO global bathymetric grid via the OpenTopoData API (worldwide
    /// coverage, ~450 m grid).
    private static func fromGebco(latitude: Double, longitude: Double) async -> DepthInfo? {
        struct Response: Decodable {
            struct Result: Decodable {
                let elevation: Double?
            }
            let status: String?
            let results: [Result]?
        }
        let url = URL(
            string: "https://api.opentopodata.org/v1/gebco2020?locations=\(latitude),\(longitude)"
        )!
        guard
            let response: Response = await HTTP.fetchJSON(from: url, timeout: 8),
            response.status == "OK",
            let elevation = response.results?.first?.elevation
        else { return nil }
        return DepthInfo(elevation: elevation, source: "GEBCO 2020", resolution: "≈450 m grid")
    }
}
