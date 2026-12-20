// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import WatchKit

@main
struct SKYatNightWatchApp: App {
    @State private var model = AppModel()
    var body: some Scene { WindowGroup { WatchRootView().environment(model) } }
}

struct WatchRootView: View {
    enum Page: String { case tonight, alarms, light }
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase
    @State private var page = Page(rawValue: UserDefaults.standard.string(forKey: "page") ?? "") ?? .tonight

    var body: some View {
        TabView(selection: $page) {
            WatchTonightView().tag(Page.tonight)
            WatchAlarmView().tag(Page.alarms)
            RedLightView().tag(Page.light)
        }
        .tabViewStyle(.verticalPage)
        .tint(.luminousCyan).foregroundStyle(Color.starlight)
        .nightVision(model.state.nightVision)
        .onChange(of: phase) { _, p in if p == .active { model.refresh() } }
        .task { while !Task.isCancelled { model.tick(); try? await Task.sleep(for: .seconds(60)) } }
    }
}

struct WatchTonightView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let p = AstroEngine.moonPhase(model.now), n = model.tonight
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        MoonDisc(phase: p, southern: model.site.latitude < 0).frame(width: 46)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(p.percent)%").font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
                            Text(p.name).font(.caption2).foregroundStyle(Color.mist)
                        }
                        Spacer(minLength: 0)
                        LogoView(size: 34)
                    }
                    if let t = model.nextTwilight {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(t.kind.shortTitle) \(SkyFormat.time(t.date, model.zone))").font(.headline)
                            Text(t.date, style: .relative).font(.system(.title3, design: .rounded).weight(.semibold)).monospacedDigit().foregroundStyle(Color.luminousCyan)
                        }
                    } else { Text("No full darkness this week").font(.headline) }
                    NightChart(samples: model.samples, now: model.now, zone: model.zone, showsHours: false).frame(height: 54)
                    fact("Without Moon", SkyFormat.range(n.moonlessDarkness, model.zone))
                    fact("Milky Way core", SkyFormat.range(n.coreWindow, model.zone))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(model.site.displayName).font(.footnote.weight(.semibold))
                        Text(SkyFormat.coordinates(model.site.latitude, model.site.longitude)).font(.caption2).monospacedDigit().foregroundStyle(Color.luminousCyan)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
            }
            .containerBackground(for: .navigation) { NightBackground(starCount: 50).nightVision(model.state.nightVision) }
            .navigationTitle("Tonight")
        }
    }
    private func fact(_ title: LocalizedStringKey, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) { Text(title).font(.caption2).foregroundStyle(Color.mist); Text(value ?? String(localized: "Not tonight")).font(.footnote.weight(.semibold)).monospacedDigit() }
    }
}

struct WatchAlarmView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        NavigationStack {
            List {
                if model.alarms.isEmpty { Text("Set alarms on your iPhone. They appear here.").font(.footnote).foregroundStyle(Color.mist).listRowBackground(Color.clear) }
                ForEach(model.alarms) { a in
                    let next = a.next(after: model.now, at: model.site)
                    Toggle(isOn: Binding(get: { a.isEnabled }, set: { model.setAlarm(a.id, enabled: $0) })) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(SkyFormat.time(next ?? a.date - Double(a.leadMinutes) * 60, model.zone)).font(.system(.title3, design: .rounded).weight(.semibold)).monospacedDigit()
                            Text(a.title).font(.caption2)
                            Text(a.isEnabled ? next.map { SkyFormat.day($0, model.zone) } ?? String(localized: "Passed") : String(localized: "Off")).font(.caption2).foregroundStyle(Color.mist)
                        }
                    }
                }
                Button { WKInterfaceDevice.current().play(.notification) } label: { Label("Feel the alarm", systemImage: "applewatch.radiowaves.left.and.right").font(.footnote) }
            }
            .containerBackground(for: .navigation) { NightBackground(starCount: 50).nightVision(model.state.nightVision) }
            .navigationTitle("Alarms")
        }
    }
}

/// A dim red lamp for reading a star chart, and the switch for red light mode.
struct RedLightView: View {
    @Environment(AppModel.self) private var model
    @State private var level = 0.5
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Text("Turn the Digital Crown to dim").font(.caption2).foregroundStyle(.black.opacity(0.8)).multilineTextAlignment(.center)
                Toggle("Red mode", isOn: Binding(get: { model.state.nightVision }, set: { model.setNightVision($0) })).font(.footnote).padding(8).background(.black.opacity(0.55), in: .capsule)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(for: .navigation) { Color(red: 0.12 + 0.88 * level, green: 0, blue: 0) }
        }
        .focusable()
        .digitalCrownRotation($level, from: 0, through: 1, by: 0.02, sensitivity: .low)
    }
}
