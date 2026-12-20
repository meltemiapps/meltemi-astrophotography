// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import WidgetKit

struct SkyEntry: TimelineEntry {
    let date: Date
    let state: SkyState
    let tonight: NightSummary
    let samples: [SkySample]
    let phase: MoonPhase
    let twilight: (date: Date, kind: TwilightKind)?
    let alarm: (alarm: ShootAlarm, date: Date)?
    /// Brings the widget to the top of the Smart Stack in the two hours before something happens.
    let relevance: TimelineEntryRelevance?

    init(date: Date, state: SkyState, needsChart: Bool = false) {
        let s = state.site
        self.date = date; self.state = state
        tonight = AstroEngine.tonight(date, latitude: s.latitude, longitude: s.longitude)
        samples = needsChart ? AstroEngine.samples(tonight.interval, step: 900, latitude: s.latitude, longitude: s.longitude) : []
        phase = AstroEngine.moonPhase(date)
        twilight = AstroEngine.nextTwilight(after: date, latitude: s.latitude, longitude: s.longitude)
        alarm = state.nextAlarm(after: date)
        let next = [twilight?.date, alarm?.date].compactMap { $0 }.min()
        relevance = TimelineEntryRelevance(score: next.map { $0.timeIntervalSince(date) < 7200 ? 80 : 10 } ?? 0)
    }
    var zone: TimeZone { state.site.timeZone }
}

/// Works everything out on the device from the shared state. New entries start whenever a countdown ends.
struct SkyProvider: TimelineProvider {
    private func entry(_ date: Date, _ state: SkyState, _ c: Context) -> SkyEntry {
        SkyEntry(date: date, state: state, needsChart: c.family == .accessoryRectangular ? false : !Self.isAccessory(c.family))
    }
    private static func isAccessory(_ f: WidgetFamily) -> Bool {
        #if os(watchOS)
        true
        #else
        [.accessoryCircular, .accessoryInline, .accessoryRectangular].contains(f)
        #endif
    }
    func placeholder(in context: Context) -> SkyEntry { entry(.now, SkyState(), context) }
    func getSnapshot(in context: Context, completion: @escaping (SkyEntry) -> Void) { completion(entry(.now, SkyStore.shared.load(), context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SkyEntry>) -> Void) {
        let state = SkyStore.shared.load(), now = Date.now
        let first = entry(now, state, context)
        var dates = (1..<9).map { now + Double($0) * 3600 }
        dates += [first.twilight?.date, first.alarm?.date, first.tonight.sunrise].compactMap { $0 }.filter { $0 > now && $0 < now + 8 * 3600 }.map { $0 + 1 }
        completion(Timeline(entries: [first] + dates.sorted().map { entry($0, state, context) }, policy: .atEnd))
    }
}

struct SkyWidgetView: View {
    let entry: SkyEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .foregroundStyle(Color.starlight)
            .nightVision(entry.state.nightVision)
            .containerBackground(for: .widget) { AegeanGlassTheme.background.nightVision(entry.state.nightVision) }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryInline: inline
        case .accessoryRectangular: rectangular
        #if os(watchOS)
        case .accessoryCorner:
            MoonDisc(phase: entry.phase).widgetLabel {
                if let n = next { Text("\(n.title) \(SkyFormat.time(n.date, entry.zone))") } else { Text("\(entry.phase.percent)% lit") }
            }
        default: circular
        #else
        case .systemSmall: small
        case .systemMedium: medium
        case .systemLarge: large
        default: small
        #endif
        }
    }

    /// Whichever comes first: the next alarm or the next change of darkness.
    private var next: (title: String, symbol: String, date: Date)? {
        let t = entry.twilight.map { (title: $0.kind.shortTitle, symbol: $0.kind == .start ? "moon.stars.fill" : "sun.horizon.fill", date: $0.date) }
        let a = entry.alarm.map { (title: $0.alarm.title, symbol: $0.alarm.kind.symbol, date: $0.date) }
        guard let t else { return a }
        guard let a else { return t }
        return a.date <= t.date ? a : t
    }

    private var circular: some View {
        Gauge(value: entry.phase.illumination) { Image(systemName: "moon.fill") } currentValueLabel: {
            VStack(spacing: -1) { Image(systemName: "moon.fill").font(.system(size: 9)); Text("\(entry.phase.percent)").font(.system(.body, design: .rounded).weight(.semibold)) }
        }
        .gaugeStyle(.accessoryCircular)
        .accessibilityLabel(entry.phase.name).accessibilityValue(Text("\(entry.phase.percent)% lit"))
    }
    private var inline: some View {
        Group {
            if let n = next { Label("\(n.title) \(SkyFormat.time(n.date, entry.zone))", systemImage: n.symbol) } else { Label("Moon \(entry.phase.percent)%", systemImage: "moon.fill") }
        }
    }
    private var rectangular: some View {
        HStack(spacing: 8) {
            MoonDisc(phase: entry.phase, southern: entry.state.site.latitude < 0).frame(width: 30)
            VStack(alignment: .leading, spacing: 1) {
                if let n = next {
                    Text(n.title).font(.headline).lineLimit(1).widgetAccentable()
                    Text(n.date, style: .relative).font(.subheadline.monospacedDigit()).lineLimit(1)
                } else { Text("No full darkness").font(.headline).lineLimit(1).widgetAccentable() }
                Text("Moon \(entry.phase.percent)%").font(.caption).foregroundStyle(Color.mist).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }

    #if os(iOS)
    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                MoonDisc(phase: entry.phase, southern: entry.state.site.latitude < 0).frame(width: 42)
                Spacer()
                Text("\(entry.phase.percent)%").font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
            }
            Spacer(minLength: 0)
            if let n = next {
                Text(n.title).font(.caption).foregroundStyle(Color.mist).lineLimit(1)
                Text(n.date, style: .relative).font(.system(.headline, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            } else { Text("No full darkness soon").font(.caption) }
            Text(coordinates).font(.caption2).monospacedDigit().foregroundStyle(Color.luminousCyan).lineLimit(1).minimumScaleFactor(0.6)
        }
    }
    private var medium: some View {
        HStack(spacing: 16) {
            VStack(spacing: 6) {
                MoonDisc(phase: entry.phase, southern: entry.state.site.latitude < 0).frame(width: 62)
                Text("\(entry.phase.percent)%").font(.system(.headline, design: .rounded)).monospacedDigit()
            }
            VStack(alignment: .leading, spacing: 6) { place; events }
        }
    }
    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                place
                Spacer()
                MoonDisc(phase: entry.phase, southern: entry.state.site.latitude < 0).frame(width: 48)
            }
            NightChart(samples: entry.samples, now: entry.date, zone: entry.zone)
            line("Moon", "\(entry.phase.name), \(entry.phase.percent)%", "moon.fill")
            line("Milky Way core", SkyFormat.range(entry.tonight.coreWindow, entry.zone) ?? String(localized: "Not tonight"), "sparkles")
            events
        }
    }
    private var coordinates: String { SkyFormat.coordinates(entry.state.site.latitude, entry.state.site.longitude) }
    private var place: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(entry.state.site.displayName).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text(coordinates).font(.caption).monospacedDigit().foregroundStyle(Color.luminousCyan).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
    private var events: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let t = entry.twilight { countdown(t.kind.shortTitle, t.date, "moon.stars.fill") } else { line("Full darkness", String(localized: "Not this week"), "moon.stars.fill") }
            if let a = entry.alarm { countdown(a.alarm.title, a.date, a.alarm.kind.symbol) } else { line("Alarm", String(localized: "None set"), "alarm") }
        }
    }
    private func countdown(_ title: String, _ date: Date, _ symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(Color.luminousCyan).frame(width: 18)
            Text("\(title) \(SkyFormat.time(date, entry.zone))").lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 4)
            Text(date, style: .relative).monospacedDigit().multilineTextAlignment(.trailing).lineLimit(1).frame(maxWidth: 96, alignment: .trailing).minimumScaleFactor(0.7)
        }
        .font(.caption)
    }
    private func line(_ title: LocalizedStringKey, _ value: String, _ symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(Color.luminousCyan).frame(width: 18)
            Text(title); Spacer(minLength: 4); Text(value).foregroundStyle(Color.mist).lineLimit(1)
        }
        .font(.caption)
    }
    #endif
}

struct TonightWidget: Widget {
    private var families: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline]
        #else
        [.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]
        #endif
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Tonight", provider: SkyProvider()) { SkyWidgetView(entry: $0) }
            .configurationDisplayName("Tonight’s sky")
            .description("Moon, next full darkness, your next alarm and your coordinates.")
            .supportedFamilies(families)
    }
}
