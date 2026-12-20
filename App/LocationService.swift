// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import CoreLocation
import Observation

/// Reads the position only while the app is on screen and only after you ask for it. Nothing is stored except the place you choose.
@Observable @MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    enum Status { case idle, searching, live, denied, unavailable }
    private(set) var status = Status.idle
    private(set) var coordinate: CLLocationCoordinate2D?
    private(set) var altitude: Double?
    private(set) var accuracy: Double?
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var wanted = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 10
    }

    var isAuthorized: Bool { manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways }

    func start() {
        wanted = true
        switch manager.authorizationStatus {
        case .notDetermined: status = .searching; manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: if status != .live { status = .searching }; manager.startUpdatingLocation()
        default: status = .denied
        }
    }
    func stop() { wanted = false; manager.stopUpdatingLocation(); if status != .denied { status = .idle } }
    func pause() { manager.stopUpdatingLocation() }
    func resume() { if wanted { start() } }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in if self.wanted { self.start() } }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let l = locations.last, l.horizontalAccuracy >= 0 else { return }
        Task { @MainActor in
            guard self.wanted else { return }
            self.coordinate = l.coordinate; self.accuracy = l.horizontalAccuracy
            self.altitude = l.verticalAccuracy > 0 ? l.altitude : nil
            self.status = .live
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        let denied = (error as? CLError)?.code == .denied
        Task { @MainActor in
            if denied { self.status = .denied } else if self.coordinate == nil { self.status = .unavailable }
        }
    }
}
