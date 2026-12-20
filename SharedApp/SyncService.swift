// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation
import WatchConnectivity

/// Keeps the iPhone and the Apple Watch in step over Apple's WatchConnectivity, which links only your own paired devices.
final class SyncService: NSObject, WCSessionDelegate, Sendable {
    private let received: @MainActor @Sendable (SkyState) -> Void
    private let ready: @MainActor @Sendable () -> Void
    private let haptic: @MainActor @Sendable () -> Void

    init(received: @escaping @MainActor @Sendable (SkyState) -> Void, ready: @escaping @MainActor @Sendable () -> Void, haptic: @escaping @MainActor @Sendable () -> Void) {
        self.received = received; self.ready = ready; self.haptic = haptic
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// The system delivers the newest state, even when the other app is closed now.
    func send(_ state: SkyState) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated, let data = try? JSONEncoder().encode(state) else { return }
        #if os(iOS)
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        #endif
        try? WCSession.default.updateApplicationContext(["state": data])
    }

    /// Plays the alarm haptic on the watch. Returns false when the watch app is not open.
    func previewHaptic() -> Bool {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated, WCSession.default.isReachable else { return false }
        WCSession.default.sendMessage(["haptic": true], replyHandler: nil)
        return true
    }

    private func take(_ context: [String: Any]) {
        guard let data = context["state"] as? Data, let s = try? JSONDecoder().decode(SkyState.self, from: data) else { return }
        Task { @MainActor in received(s) }
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: (any Error)?) {
        guard state == .activated else { return }
        take(session.receivedApplicationContext)
        Task { @MainActor in ready() }
    }
    func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) { take(context) }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if message["haptic"] != nil { Task { @MainActor in haptic() } }
    }
    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) { Task { @MainActor in ready() } }
    #endif
}
