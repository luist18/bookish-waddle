import CoreLocation
import Foundation
import Observation

/// Fetches the depth and place name for the current position, throttled so
/// the free upstream APIs (Nominatim, OpenTopoData) are re-queried only
/// after moving a meaningful distance.
@MainActor
@Observable
final class DepthViewModel {
    /// Last successful depth lookup. Kept on later failures so a flaky
    /// connection doesn't blank the display.
    private(set) var depth: DepthInfo?
    private(set) var depthUnavailable = false
    private(set) var place: String?

    /// Re-query the APIs only after moving this far, checked on this cadence,
    /// to stay well within rate limits while feeling live.
    static let refetchDistance: CLLocationDistance = 20
    static let pollInterval: Duration = .seconds(3)

    private var lastFetched: CLLocation?
    private var isFetching = false

    func refreshIfNeeded(for fix: Fix) async {
        guard !isFetching else { return }
        let location = CLLocation(latitude: fix.latitude, longitude: fix.longitude)
        if let lastFetched, location.distance(from: lastFetched) < Self.refetchDistance {
            return
        }

        isFetching = true
        lastFetched = location
        defer { isFetching = false }

        async let depthResult = BathymetryService.depth(
            latitude: fix.latitude, longitude: fix.longitude)
        async let placeResult = GeocodingService.placeName(
            latitude: fix.latitude, longitude: fix.longitude)

        if let info = await depthResult {
            depth = info
            depthUnavailable = false
        } else {
            depthUnavailable = true
        }
        if let name = await placeResult {
            place = name
        }
    }
}
