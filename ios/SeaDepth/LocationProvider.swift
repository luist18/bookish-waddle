import CoreLocation
import Observation

/// A single GPS position fix.
struct Fix: Equatable {
    let latitude: Double
    let longitude: Double
    /// Horizontal accuracy radius in meters.
    let accuracy: Double
}

/// Streams GPS fixes from CoreLocation and exposes them for SwiftUI.
///
/// Created on the main thread, so CoreLocation delivers all delegate
/// callbacks on the main run loop — no extra synchronization needed.
@Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private(set) var fix: Fix?
    private(set) var errorMessage: String?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .otherNavigation
    }

    /// Requests permission if needed and starts streaming location updates.
    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            errorMessage = Self.deniedMessage
        default:
            manager.startUpdatingLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            errorMessage = nil
            manager.startUpdatingLocation()
        case .denied, .restricted:
            errorMessage = Self.deniedMessage
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        fix = Fix(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy
        )
        errorMessage = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // .locationUnknown is transient — CoreLocation keeps trying.
        if let clError = error as? CLError, clError.code == .locationUnknown { return }
        if fix == nil {
            errorMessage = "Unable to get your location. Make sure GPS is enabled."
        }
    }

    private static let deniedMessage =
        "Location access denied. Allow location for Sea Depth in Settings to see the sea depth."
}
