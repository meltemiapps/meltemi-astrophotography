// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI

extension Color {
    init(hex: UInt32) { self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    static let deepNight = Color(hex: 0x071426)
    static let aegeanTrench = Color(hex: 0x0E2B4E)
    static let midAegean = Color(hex: 0x1D5B8F)
    static let luminousCyan = Color(hex: 0x5EC8F8)
    static let starlight = Color(hex: 0xF0F7FF)
    static let nightRed = Color(hex: 0xFF3B30)
    /// The brass of the telescope in the icon. Used for the Milky Way core and warnings.
    static let brass = Color(hex: 0xE3B878)
    static let mist = Color.starlight.opacity(0.78)
}

enum AegeanGlassTheme {
    static let background = LinearGradient(stops: [.init(color: .deepNight, location: 0), .init(color: .aegeanTrench, location: 0.62), .init(color: Color(hex: 0x174872), location: 1)],
                                           startPoint: .top, endPoint: .bottom)
    /// Light caught on the top and leading edge of the glass.
    static let rim = LinearGradient(stops: [.init(color: .white.opacity(0.62), location: 0), .init(color: .luminousCyan.opacity(0.22), location: 0.3),
                                            .init(color: .white.opacity(0.06), location: 0.65), .init(color: .luminousCyan.opacity(0.28), location: 1)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardRadius: CGFloat = 26
}

/// Deep blue with a quiet field of stars that stays still, so nothing moves behind the text.
struct NightBackground: View {
    var starCount = 130
    var body: some View {
        ZStack {
            AegeanGlassTheme.background
            Canvas { g, size in
                var seed: UInt64 = 0x5EC8F8
                func next() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 40) / Double(1 << 24) }
                for _ in 0..<starCount {
                    let x = next() * size.width, y = pow(next(), 1.5) * size.height, m = next(), r = 0.35 + m * m * 1.0
                    g.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.starlight.opacity(0.14 + 0.5 * m * m)))
                }
            }
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// A pane of glass. System Liquid Glass from version 26, a frosted material before that.
struct GlassCard: ViewModifier {
    var padding: CGFloat = 16
    var radius = AegeanGlassTheme.cardRadius
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if solid || contrast == .increased {
                inner.background(Color.deepNight, in: shape)
            } else if #available(iOS 26, watchOS 26, *) {
                inner.glassEffect(.regular.tint(Color.aegeanTrench.opacity(0.55)), in: shape)
            } else {
                inner.background { shape.fill(.ultraThinMaterial).overlay { shape.fill(Color.aegeanTrench.opacity(0.5)) } }
            }
        }
        .overlay { shape.strokeBorder(AegeanGlassTheme.rim, lineWidth: 0.8).allowsHitTesting(false) }
        .shadow(color: .black.opacity(0.28), radius: 14, y: 8)
    }
}

struct GlassPill: ViewModifier {
    var selected = false
    func body(content: Content) -> some View {
        let c = content.foregroundStyle(selected ? Color.deepNight : .starlight)
        if #available(iOS 26, watchOS 26, *) {
            c.glassEffect(selected ? .regular.tint(.luminousCyan).interactive() : .regular.interactive(), in: .capsule)
        } else {
            c.background(selected ? AnyShapeStyle(Color.luminousCyan) : AnyShapeStyle(.ultraThinMaterial), in: .capsule)
                .overlay { Capsule().strokeBorder(AegeanGlassTheme.rim, lineWidth: 0.8) }
        }
    }
}

struct GlassButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).multilineTextAlignment(.center)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .modifier(GlassPill(selected: prominent && isEnabled))
            .opacity(configuration.isPressed ? 0.75 : isEnabled ? 1 : 0.5)
            .contentShape(.capsule)
    }
}

/// Turns everything underneath into dim red, which keeps your eyes adapted to the dark.
struct NightVision: ViewModifier {
    let isOn: Bool
    func body(content: Content) -> some View {
        content.grayscale(isOn ? 1 : 0).colorMultiply(isOn ? Color(red: 0.78, green: 0.10, blue: 0.06) : .white)
    }
}

extension View {
    func glassCard(padding: CGFloat = 16, radius: CGFloat = AegeanGlassTheme.cardRadius) -> some View { modifier(GlassCard(padding: padding, radius: radius)) }
    func glassPill(selected: Bool = false) -> some View { modifier(GlassPill(selected: selected)) }
    func nightVision(_ isOn: Bool) -> some View { modifier(NightVision(isOn: isOn)) }
}

/// The glass telescope from the app icon, without the empty margin around the pane.
struct LogoView: View {
    var size: CGFloat = 34
    var body: some View {
        Image("Logo").resizable().scaledToFill().scaleEffect(1.115)
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.2, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// The Moon as it is lit now, north up. Drawn, so it needs no pictures.
struct MoonDisc: View {
    let phase: MoonPhase
    var southern = false
    var body: some View {
        Canvas { g, size in
            let r = min(size.width, size.height) / 2, c = CGPoint(x: size.width / 2, y: size.height / 2)
            let disc = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            g.fill(disc, with: .color(Color(hex: 0x2A4767)))
            g.clip(to: disc)
            // The lit half's outer edge is a half circle; the terminator is half an ellipse with this half-width.
            let k = r * (1 - 2 * phase.illumination), side: Double = phase.isWaxing != southern ? 1 : -1
            var lit = Path()
            for i in 0...60 { let a = -Double.pi / 2 + Double(i) / 60 * .pi; let p = CGPoint(x: c.x + side * r * cos(a), y: c.y + r * sin(a)); i == 0 ? lit.move(to: p) : lit.addLine(to: p) }
            for i in 0...60 { let a = Double.pi / 2 - Double(i) / 60 * .pi; lit.addLine(to: CGPoint(x: c.x + side * k * cos(a), y: c.y + r * sin(a))) }
            lit.closeSubpath()
            g.fill(lit, with: .linearGradient(Gradient(colors: [.starlight, Color(hex: 0xC3D9EC)]), startPoint: CGPoint(x: c.x, y: c.y - r), endPoint: CGPoint(x: c.x, y: c.y + r)))
            g.clip(to: lit)
            for (x, y, s) in [(-0.3, -0.35, 0.3), (0.2, -0.25, 0.2), (0.38, 0.02, 0.17), (-0.45, 0.1, 0.24), (-0.1, 0.45, 0.14)] {
                g.fill(Path(ellipseIn: CGRect(x: c.x + (southern ? -x : x) * r - s * r, y: c.y + (southern ? -y : y) * r - s * r, width: 2 * s * r, height: 2 * s * r)), with: .color(Color.midAegean.opacity(0.2)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement().accessibilityLabel(phase.name).accessibilityValue(Text("\(phase.percent)% lit"))
    }
}

/// The whole night in one picture, noon to noon: how dark the sky gets, where the Moon is and when the Milky Way core is up.
struct NightChart: View {
    let samples: [SkySample]
    let now: Date
    let zone: TimeZone
    var showsHours = true

    static func sky(_ sun: Double) -> Color {
        switch sun {
        case 0.0...: Color(hex: 0x6FB7E0)
        case (-6)...: Color(hex: 0x3F86B8)
        case (-12)...: Color(hex: 0x1D5B8F)
        case (-18)...: Color(hex: 0x123B66)
        default: Color(hex: 0x040C18)
        }
    }

    var body: some View {
        Canvas { g, size in
            guard let first = samples.first?.date, let last = samples.last?.date, last > first else { return }
            let labels = showsHours ? 16.0 : 0, h = size.height - labels, span = last.timeIntervalSince(first)
            func x(_ d: Date) -> Double { d.timeIntervalSince(first) / span * size.width }
            func y(_ altitude: Double) -> Double { h * (1 - max(0, min(1, altitude / 80))) }
            let frame = Path(roundedRect: CGRect(x: 0, y: 0, width: size.width, height: h), cornerRadius: 12)
            var chart = g
            chart.clip(to: frame)
            for (a, b) in zip(samples, samples.dropFirst()) {
                chart.fill(Path(CGRect(x: x(a.date), y: 0, width: x(b.date) - x(a.date) + 0.6, height: h)), with: .color(Self.sky((a.sun + b.sun) / 2)))
            }
            func curve(_ value: (SkySample) -> Double, _ color: Color, when shown: (SkySample) -> Bool) {
                var line = Path(), area = Path(), open = false, lastX = 0.0
                for s in samples {
                    if value(s) > 0 && shown(s) {
                        let p = CGPoint(x: x(s.date), y: y(value(s)))
                        if open { line.addLine(to: p); area.addLine(to: p) } else { line.move(to: p); area.move(to: CGPoint(x: p.x, y: h)); area.addLine(to: p) }
                        open = true; lastX = p.x
                    } else if open { area.addLine(to: CGPoint(x: lastX, y: h)); area.closeSubpath(); open = false }
                }
                if open { area.addLine(to: CGPoint(x: lastX, y: h)); area.closeSubpath() }
                chart.fill(area, with: .color(color.opacity(0.16)))
                chart.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            curve(\.moon, .starlight) { _ in true }
            curve(\.core, .brass) { $0.sun < -18 }
            if now >= first && now <= last {
                var line = Path(); line.move(to: CGPoint(x: x(now), y: 0)); line.addLine(to: CGPoint(x: x(now), y: h))
                chart.stroke(line, with: .color(.luminousCyan), lineWidth: 2)
            }
            g.stroke(frame, with: .color(.white.opacity(0.22)), lineWidth: 0.8)
            guard showsHours else { return }
            var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
            var hour = calendar.nextDate(after: first, matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? first
            while hour < last {
                let v = calendar.component(.hour, from: hour)
                if v % 6 == 0 && x(hour) > 12 && x(hour) < size.width - 12 {
                    g.draw(Text(verbatim: String(format: "%02d", v)).font(.caption2.monospacedDigit()).foregroundStyle(Color.mist), at: CGPoint(x: x(hour), y: h + 9))
                }
                hour += 3600
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Chart of tonight’s darkness, Moon and Milky Way core")
    }
}
