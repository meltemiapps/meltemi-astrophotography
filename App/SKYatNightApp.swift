// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import UserNotifications

@main
struct SKYatNightApp: App {
    @State private var model: AppModel
    @State private var location = LocationService()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
        if ProcessInfo.processInfo.arguments.contains("-uitest") {
            let store = SkyStore(suite: "uitest")
            store.reset()
            for key in [KitChecklist.key, "gear-level"] { UserDefaults.standard.removeObject(forKey: key) }
            _model = State(initialValue: AppModel(store: store, isTest: true))
        } else {
            _model = State(initialValue: AppModel())
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(model).environment(location)
        }
    }
}

enum AppTab: String, Hashable { case tonight, gear, alarms, field, theory }

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    @Environment(\.scenePhase) private var phase
    @State private var tab = AppTab(rawValue: UserDefaults.standard.string(forKey: "tab") ?? "") ?? .tonight

    var body: some View {
        // A tab bar on iPhone. On iPad the same tabs turn into a sidebar.
        TabView(selection: $tab) {
            Tab("Tonight", systemImage: "moon.stars.fill", value: AppTab.tonight) { DashboardView() }
            Tab("Gear", systemImage: "camera.fill", value: AppTab.gear) { GearGuideView() }
            Tab("Alarms", systemImage: "alarm.fill", value: AppTab.alarms) { AlarmsView() }
            Tab("Field Guide", systemImage: "map.fill", value: AppTab.field) { FieldGuideView() }
            Tab("Theory", systemImage: "book.fill", value: AppTab.theory) { TheoryView() }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(.luminousCyan)
        .nightVision(model.state.nightVision)
        .statusBarHidden(model.state.nightVision)
        .preferredColorScheme(.dark)
        .onChange(of: phase) { _, p in
            if p == .active { model.refresh(); location.resume(); ShootActivityController.endPast() } else if p == .background { location.pause() }
        }
        .task { while !Task.isCancelled { model.tick(); try? await Task.sleep(for: .seconds(30)) } }
        .onOpenURL { url in if url.scheme == "skyatnight", let t = AppTab(rawValue: url.host() ?? "") { tab = t } }
    }
}

/// The frame every tab shares: starry background, scrolling content, logo, red light switch and settings.
struct Screen<Content: View, Extra: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var content: Content
    @ViewBuilder var extra: Extra
    @Environment(AppModel.self) private var model
    @State private var showsSettings = false

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content, @ViewBuilder extra: () -> Extra = { EmptyView() }) {
        self.title = title; self.content = content(); self.extra = extra()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) { content }
                    .padding(.horizontal, 16).padding(.bottom, 28).padding(.top, 4)
                    .frame(maxWidth: 1100).frame(maxWidth: .infinity)
            }
            .background { NightBackground() }
            .foregroundStyle(Color.starlight)
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { LogoView(size: 34) }
                    .withoutGlass()
                ToolbarItemGroup(placement: .topBarTrailing) {
                    extra
                    Button { model.setNightVision(!model.state.nightVision) } label: {
                        Label(model.state.nightVision ? "Turn red light off" : "Turn red light on", systemImage: model.state.nightVision ? "eye.fill" : "eye")
                    }
                    .accessibilityIdentifier("night-vision")
                    Button { showsSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                        .accessibilityIdentifier("settings")
                }
            }
            .sheet(isPresented: $showsSettings) { SettingsView().nightSheet(model) }
        }
    }
}

extension ToolbarItem where ID == () {
    /// The logo is a picture and not a button, so it gets no glass capsule of its own.
    @ToolbarContentBuilder func withoutGlass() -> some ToolbarContent {
        if #available(iOS 26, *) { sharedBackgroundVisibility(.hidden) } else { self }
    }
}

extension View {
    /// Sheets are separate from the window's content, so each one needs the red filter and the colours again.
    func nightSheet(_ model: AppModel) -> some View {
        self.foregroundStyle(Color.starlight).tint(.luminousCyan)
            .nightVision(model.state.nightVision)
            .presentationBackground { NightBackground(starCount: 60).nightVision(model.state.nightVision) }
            .preferredColorScheme(.dark)
    }
}

struct SectionTitle: View {
    let text: LocalizedStringKey
    var body: some View { Text(text).font(.title3.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader) }
}

/// A name on the left and a value on the right, stacked when the text is very large.
struct FactRow: View {
    let label: LocalizedStringKey
    let value: String
    var symbol: String?
    @Environment(\.dynamicTypeSize) private var size
    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        layout {
            if let symbol { Image(systemName: symbol).foregroundStyle(Color.luminousCyan).frame(width: 22).accessibilityHidden(true) }
            Text(label).foregroundStyle(Color.mist)
            if !size.isAccessibilitySize { Spacer(minLength: 8) }
            Text(value).fontWeight(.medium).monospacedDigit().multilineTextAlignment(size.isAccessibilitySize ? .leading : .trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}
