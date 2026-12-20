// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import ActivityKit
import SwiftUI
import WidgetKit

@main
struct SkyWidgets: WidgetBundle {
    var body: some Widget {
        TonightWidget()
        ShootLiveActivity()
    }
}

struct ShootLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShootActivityAttributes.self) { c in
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    LogoView(size: 44)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.attributes.title).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                        Text(c.attributes.siteName).font(.subheadline).foregroundStyle(Color.mist).lineLimit(1)
                    }
                    Spacer()
                    Countdown(start: c.attributes.start, target: c.state.target, isOver: c.isStale).font(.system(size: 32, weight: .semibold, design: .rounded)).frame(maxWidth: 130, alignment: .trailing)
                }
                Progress(start: c.attributes.start, target: c.state.target)
                HStack {
                    Text(c.attributes.coordinates).monospacedDigit()
                    Spacer()
                    Label("Moon \(c.state.moonPercent)%", systemImage: "moon.fill")
                }
                .font(.caption).foregroundStyle(Color.mist)
            }
            .foregroundStyle(Color.starlight).padding(16)
            .background(AegeanGlassTheme.background)
            .activityBackgroundTint(.deepNight).activitySystemActionForegroundColor(.starlight)
            .widgetURL(URL(string: "skyatnight://tonight"))
        } dynamicIsland: { c in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: c.attributes.symbol).font(.title2).foregroundStyle(Color.luminousCyan) }
                DynamicIslandExpandedRegion(.trailing) { Label("\(c.state.moonPercent)%", systemImage: "moon.fill").font(.subheadline) }
                DynamicIslandExpandedRegion(.center) { Text(c.attributes.title).font(.headline).lineLimit(1) }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        Countdown(start: c.attributes.start, target: c.state.target, isOver: c.isStale).font(.system(size: 34, weight: .semibold, design: .rounded)).multilineTextAlignment(.center)
                        Progress(start: c.attributes.start, target: c.state.target)
                    }
                }
            } compactLeading: {
                Image(systemName: c.attributes.symbol).foregroundStyle(Color.luminousCyan)
            } compactTrailing: {
                Countdown(start: c.attributes.start, target: c.state.target, isOver: c.isStale).font(.caption).frame(maxWidth: 56)
            } minimal: {
                Image(systemName: c.attributes.symbol).foregroundStyle(Color.luminousCyan)
            }
            .keylineTint(.luminousCyan).widgetURL(URL(string: "skyatnight://tonight"))
        }
    }
}

private struct Countdown: View {
    let start, target: Date
    let isOver: Bool
    var body: some View {
        Group { if isOver || target <= start { Text("Now") } else { Text(timerInterval: start...target, countsDown: true) } }
            .monospacedDigit().multilineTextAlignment(.trailing).lineLimit(1).minimumScaleFactor(0.6)
    }
}
private struct Progress: View {
    let start, target: Date
    var body: some View {
        ProgressView(timerInterval: start...max(target, start + 1), countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }).tint(.luminousCyan)
    }
}
