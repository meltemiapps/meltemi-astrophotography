// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import MapKit
import SwiftUI

struct DashboardView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    @Environment(\.horizontalSizeClass) private var width
    @State private var activityMessage: String?

    var body: some View {
        Screen("Tonight") {
            TonightCard()
            if width == .regular {
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 18) { MapCard(height: 400); SkyQualityCard() }
                    VStack(spacing: 18) { CoreCard(); MoonCard(); TimesCard(); countdown }
                }
            } else {
                MapCard(height: 290); CoreCard(); MoonCard(); SkyQualityCard(); TimesCard(); countdown
            }
        }
        .onChange(of: location.coordinate?.latitude) { follow() }
        .onChange(of: location.coordinate?.longitude) { follow() }
        .alert("Lock Screen countdown", isPresented: Binding(get: { activityMessage != nil }, set: { if !$0 { activityMessage = nil } })) {
            Button("OK") {}
        } message: { Text(activityMessage ?? "") }
    }

    /// Moves the chosen place along with you, but only after half a kilometre, because the sky does not change over less.
    private func follow() {
        guard let c = location.coordinate else { return }
        let site = Site.live(latitude: c.latitude, longitude: c.longitude)
        if model.site.kind != .live || model.site.distance(latitude: c.latitude, longitude: c.longitude) > 0.5 { model.select(site) }
    }

    private var countdown: some View {
        Button { activityMessage = ShootActivityController.start(model) } label: { Label("Show countdown on Lock Screen", systemImage: "lock.iphone") }
            .buttonStyle(GlassButtonStyle(prominent: true))
            .accessibilityIdentifier("start-activity")
    }
}

/// The answer to "can I shoot tonight, and when?" above the picture of the whole night.
private struct TonightCard: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let n = model.tonight
        VStack(alignment: .leading, spacing: 12) {
            Text("\(model.site.displayName), \(SkyFormat.day(n.interval.start, model.zone))").font(.subheadline).foregroundStyle(Color.mist)
            VStack(alignment: .leading, spacing: 4) {
                Text(headline(n)).font(.system(.title, design: .rounded).weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("headline")
                Text(detail(n)).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
            }
            NightChart(samples: model.samples, now: model.now, zone: model.zone).frame(height: 150)
            HStack(spacing: 16) {
                legend(.starlight, "Moon"); legend(.brass, "Milky Way core"); legend(.luminousCyan, "Now")
            }
            .font(.caption).foregroundStyle(Color.mist)
            if let t = model.nextTwilight {
                Divider().overlay(Color.white.opacity(0.2))
                HStack(alignment: .firstTextBaseline) {
                    Text(t.kind.title).foregroundStyle(Color.mist)
                    Spacer()
                    Text(t.date, style: .relative).font(.headline.monospacedDigit()).multilineTextAlignment(.trailing)
                }
                .font(.subheadline).accessibilityElement(children: .combine)
            }
        }
        .glassCard()
    }
    private func legend(_ c: Color, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 6) { Capsule().fill(c).frame(width: 14, height: 3); Text(text) }
    }
    private func headline(_ n: NightSummary) -> String {
        guard let dark = n.darkness else { return String(localized: "No full darkness tonight") }
        guard let best = n.moonlessDarkness, best.duration > 1800 else { return String(localized: "Moonlight all night") }
        return best.duration > dark.duration * 0.97 ? String(localized: "Dark all night: \(SkyFormat.range(best, model.zone) ?? "")") : String(localized: "Best from \(SkyFormat.time(best.start, model.zone)) to \(SkyFormat.time(best.end, model.zone))")
    }
    private func detail(_ n: NightSummary) -> String {
        guard let dark = n.darkness else { return String(localized: "The Sun stays less than 18° below the horizon. Shoot the Moon, planets or noctilucent clouds.") }
        guard let best = n.moonlessDarkness, best.duration > 1800 else { return String(localized: "The Moon is up and \(n.phase.percent)% lit. Use narrowband filters or shoot the Moon itself.") }
        return String(localized: "\(SkyFormat.duration(best.duration)) without Sun or Moon. Full darkness lasts \(SkyFormat.duration(dark.duration)).")
    }
}

private struct CoreCard: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let n = model.tonight
        VStack(alignment: .leading, spacing: 10) {
            Label("Milky Way core", systemImage: "sparkles").font(.headline).foregroundStyle(Color.brass)
            if let w = n.coreWindow {
                Text(SkyFormat.range(w, model.zone) ?? "").font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
                Text("Highest at \(Int((n.corePeakAltitude ?? 0).rounded()))° in full darkness.").foregroundStyle(Color.mist).font(.subheadline)
            } else {
                Text("Not visible tonight").font(.system(.title2, design: .rounded).weight(.semibold))
                Text("The core needs to be 5° up in full darkness. From northern mid-latitudes that happens from about March to September.").foregroundStyle(Color.mist).font(.subheadline)
            }
        }
        .glassCard().accessibilityElement(children: .combine)
    }
}

private struct MoonCard: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let p = AstroEngine.moonPhase(model.now), n = model.tonight
        let h = AstroEngine.moonPosition(model.now, latitude: model.site.latitude, longitude: model.site.longitude)
        HStack(spacing: 18) {
            MoonDisc(phase: p, southern: model.site.latitude < 0).frame(width: 84)
            VStack(alignment: .leading, spacing: 5) {
                Text(p.name).font(.headline)
                Text("\(p.percent)% lit").font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
                Text(h.altitude > AstroEngine.horizon ? "\(Int(h.altitude.rounded()))° above the horizon now" : "Below the horizon now").font(.subheadline).foregroundStyle(Color.mist)
                Text("Rises \(SkyFormat.time(n.moonrise, model.zone)), sets \(SkyFormat.time(n.moonset, model.zone))").font(.subheadline).foregroundStyle(Color.mist)
            }
        }
        .glassCard().accessibilityElement(children: .combine)
    }
}

private struct SkyQualityCard: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let b = model.site.bortle
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Bortle \(b)").font(.system(.title2, design: .rounded).weight(.semibold)).accessibilityIdentifier("bortle")
                Text(LightPollution.title(b)).foregroundStyle(Color.mist)
                Spacer()
                Menu {
                    Button("Use the estimate") { model.setBortle(nil) }
                    ForEach(1..<10) { c in Button("\(c)  \(LightPollution.title(c))") { model.setBortle(c) } }
                } label: { Text(model.site.measuredBortle == nil ? "Estimate" : "Set by you").font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7).glassPill() }
            }
            HStack(spacing: 4) {
                ForEach(1..<10) { c in
                    Capsule().fill(c == b ? Color.luminousCyan : Color.starlight.opacity(0.10 + 0.07 * Double(c))).frame(height: c == b ? 12 : 7)
                }
            }
            .accessibilityHidden(true)
            Text(LightPollution.advice(b)).font(.subheadline).foregroundStyle(Color.mist)
            if model.site.measuredBortle == nil {
                Text("Estimated on this device from the distance to large cities. Villages and local lamps are not counted.").font(.caption).foregroundStyle(Color.mist)
            }
        }
        .glassCard()
    }
}

private struct TimesCard: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let n = model.tonight, z = model.zone
        let sun = AstroEngine.sunPosition(model.now, latitude: model.site.latitude, longitude: model.site.longitude)
        VStack(spacing: 10) {
            FactRow(label: "Sunset", value: SkyFormat.time(n.sunset, z), symbol: "sunset.fill")
            FactRow(label: "Nautical twilight ends", value: SkyFormat.time(n.nauticalDusk, z), symbol: "scope")
            FactRow(label: "Full darkness starts", value: SkyFormat.time(n.astronomicalDusk, z), symbol: "moon.stars.fill")
            FactRow(label: "Full darkness ends", value: SkyFormat.time(n.astronomicalDawn, z), symbol: "sun.horizon.fill")
            FactRow(label: "Sunrise", value: SkyFormat.time(n.sunrise, z), symbol: "sunrise.fill")
            Divider().overlay(Color.white.opacity(0.2))
            FactRow(label: "Sun altitude now", value: "\(sun.altitude.formatted(.number.precision(.fractionLength(1))))°", symbol: "sun.max.fill")
            FactRow(label: "Local sidereal time", value: SkyFormat.hours(AstroEngine.localSiderealTime(model.now, longitude: model.site.longitude)), symbol: "clock")
            FactRow(label: "Julian date", value: AstroEngine.julianDate(model.now).formatted(.number.precision(.fractionLength(4)).grouping(.never)), symbol: "calendar")
            Text("Times are in \(z.localizedName(for: .generic, locale: .current) ?? z.identifier).").font(.caption).foregroundStyle(Color.mist).frame(maxWidth: .infinity, alignment: .leading)
        }
        .glassCard()
    }
}

// MARK: Map

private struct MapCard: View {
    let height: CGFloat
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    @State private var isLarge = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SkyMap().frame(height: height).clipShape(.rect(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Button { isLarge = true } label: { Image(systemName: "arrow.up.left.and.arrow.down.right").font(.headline).frame(width: 44, height: 44).glassPill() }
                        .accessibilityLabel("Open large map").accessibilityIdentifier("large-map").padding(8)
                }
            CoordinatesView()
            PlacePicker()
        }
        .glassCard(padding: 12)
        .fullScreenCover(isPresented: $isLarge) {
            NavigationStack {
                SkyMap().ignoresSafeArea(edges: .bottom)
                    .safeAreaInset(edge: .bottom) { VStack(alignment: .leading, spacing: 10) { CoordinatesView(); PlacePicker() }.glassCard().padding(12) }
                    .navigationTitle("Dark-sky map").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { isLarge = false }.accessibilityIdentifier("close-map") } }
            }
            .nightSheet(model)
        }
    }
}

private struct SkyMap: View {
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    @State private var camera = MapCameraPosition.automatic

    var body: some View {
        MapReader { proxy in
            Map(position: $camera) {
                if location.isAuthorized { UserAnnotation() }
                ForEach(Site.presets) { s in
                    Annotation(s.name, coordinate: CLLocationCoordinate2D(latitude: s.latitude, longitude: s.longitude)) {
                        Button { model.select(s) } label: {
                            Image(systemName: "moon.stars.fill").font(.caption).foregroundStyle(model.site.id == s.id ? Color.deepNight : .starlight)
                                .frame(width: 30, height: 30).background(model.site.id == s.id ? Color.luminousCyan : .midAegean, in: .circle)
                                .overlay { Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1) }
                        }
                        .accessibilityLabel(s.name).accessibilityIdentifier("pin-\(s.id)")
                    }
                }
                if model.site.kind == .pin {
                    Marker(model.site.displayName, systemImage: "scope", coordinate: CLLocationCoordinate2D(latitude: model.site.latitude, longitude: model.site.longitude)).tint(Color.brass)
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls { MapCompass(); MapScaleView() }
            .onTapGesture { point in
                if let c = proxy.convert(point, from: .local) { model.select(.pin(latitude: c.latitude, longitude: c.longitude)) }
            }
        }
        .onAppear { show(model.site) }
        .onChange(of: model.site.id) { _, id in if id != "pin" { withAnimation { show(model.site) } } }
        .accessibilityIdentifier("sky-map")
    }
    private func show(_ s: Site) {
        camera = .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: s.latitude, longitude: s.longitude), span: MKCoordinateSpan(latitudeDelta: 3, longitudeDelta: 3)))
    }
}

/// The live position while following you, otherwise the chosen place.
private struct CoordinatesView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    @Environment(\.openURL) private var openURL

    var body: some View {
        let live = model.site.kind == .live ? location.coordinate : nil
        let la = live?.latitude ?? model.site.latitude, lo = live?.longitude ?? model.site.longitude
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(model.site.displayName).font(.headline)
                if live != nil && location.status == .live { Text("Live").font(.caption.weight(.bold)).foregroundStyle(Color.deepNight).padding(.horizontal, 8).padding(.vertical, 2).background(Color.luminousCyan, in: .capsule) }
            }
            if !model.site.designation.isEmpty { Text(model.site.designation).font(.caption).foregroundStyle(Color.mist) }
            Text(SkyFormat.coordinates(la, lo)).font(.system(.title3, design: .rounded).weight(.semibold)).monospacedDigit()
                .textSelection(.enabled).accessibilityIdentifier("coordinates")
            Text("\(SkyFormat.sexagesimal(la, "N", "S"))  \(SkyFormat.sexagesimal(lo, "E", "W"))").font(.caption).monospacedDigit().foregroundStyle(Color.mist)
            if let a = location.altitude, live != nil { Text("\(Int(a.rounded())) m above sea level, accurate to \(Int((location.accuracy ?? 0).rounded())) m").font(.caption).foregroundStyle(Color.mist) }
            switch location.status {
            case .denied:
                HStack {
                    Text("Location is off, so the last place you chose is used.").font(.caption).foregroundStyle(Color.brass)
                    Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }.font(.caption.weight(.semibold))
                }
            case .unavailable: Text("No position yet. Go outside or choose a place on the map.").font(.caption).foregroundStyle(Color.brass)
            case .searching: Text("Finding your position…").font(.caption).foregroundStyle(Color.mist)
            case .idle, .live: EmptyView()
            }
        }
        .padding(.horizontal, 4)
    }
}

private struct PlacePicker: View {
    @Environment(AppModel.self) private var model
    @Environment(LocationService.self) private var location
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    Button { location.start() } label: { chip("My location", "location.fill", location.status == .live || location.status == .searching) }
                        .accessibilityIdentifier("my-location")
                    ForEach(Site.presets) { s in
                        Button { location.stop(); model.select(s) } label: { chip(LocalizedStringKey(s.name), "moon.stars", model.site.id == s.id) }
                            .accessibilityIdentifier("site-\(s.id)")
                    }
                }
                .padding(4)
            }
            .scrollIndicators(.hidden).clipShape(.rect(cornerRadius: 26, style: .continuous))
            Text("Tap the map to drop your own pin.").font(.caption).foregroundStyle(Color.mist).padding(.horizontal, 4)
        }
        .onChange(of: model.site.kind) { _, k in if k == .pin { location.stop() } }
    }
    private func chip(_ text: LocalizedStringKey, _ symbol: String, _ on: Bool) -> some View {
        Label(text, systemImage: symbol).font(.subheadline.weight(.medium)).lineLimit(1).padding(.horizontal, 14).frame(minHeight: 44).glassPill(selected: on)
    }
}
