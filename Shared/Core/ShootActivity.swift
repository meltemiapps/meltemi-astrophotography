// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
#if os(iOS)
import ActivityKit
import Foundation

/// The Live Activity that counts down to the next shoot on the Lock Screen and in the Dynamic Island.
struct ShootActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable { var target: Date; var moonPercent: Int }
    var title: String
    var symbol: String
    var siteName: String
    var coordinates: String
    var start: Date
}
#endif
