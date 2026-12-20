// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI

struct FieldGuideView: View {
    enum Page: String, CaseIterable { case shutter, conditions, checklist }
    @State private var page = Page.shutter
    var body: some View {
        Screen("Field Guide") {
            Picker("Page", selection: $page) {
                Text("Shutter").tag(Page.shutter); Text("Conditions").tag(Page.conditions); Text("Checklist").tag(Page.checklist)
            }
            .pickerStyle(.segmented).accessibilityIdentifier("field-page")
            switch page {
            case .shutter: ShutterView()
            case .conditions: ConditionsView()
            case .checklist: ChecklistView()
            }
        }
    }
}

private struct ShutterView: View {
    @AppStorage("calc-focal") private var focal = 20.0
    @AppStorage("calc-aperture") private var aperture = 2.8
    @AppStorage("calc-format") private var formatID = "full"
    @AppStorage("calc-pitch") private var pitch = 5.9
    @AppStorage("calc-declination") private var declination = 0.0
    private static let focals: [Double] = [8, 10, 12, 14, 16, 18, 20, 24, 28, 35, 50, 85, 100, 135, 200, 250, 300, 400, 420, 530, 550, 600, 800, 1000, 1480, 2032]
    private static let apertures: [Double] = [1.2, 1.4, 1.8, 2, 2.2, 2.5, 2.8, 3.2, 3.5, 4, 4.5, 4.9, 5.6, 6.3, 7.1, 8, 10]
    private var format: SensorFormat { SensorFormat.all.first { $0.id == formatID } ?? .fullFrame }

    var body: some View {
        let npf = ShutterCalculator.npf(aperture: aperture, pixelPitch: pitch, focalLength: focal, declination: declination) ?? 0
        let r500 = ShutterCalculator.rule500(focalLength: focal, cropFactor: format.cropFactor) ?? 0
        VStack(alignment: .leading, spacing: 12) {
            Text("Longest shutter time on a fixed tripod").font(.subheadline).foregroundStyle(Color.mist)
            HStack(alignment: .top) {
                result("NPF rule", npf, "Round stars when you zoom in", .luminousCyan, "npf-result")
                Divider().overlay(Color.white.opacity(0.2))
                result("500 rule", r500, "Fine for small prints and screens", .starlight, "rule500-result")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard()
        VStack(spacing: 18) {
            stepper("Focal length", "\(focal.formatted()) mm", Self.focals, $focal, "focal")
            stepper("Aperture", "f/\(aperture.formatted())", Self.apertures, $aperture, "aperture")
            HStack {
                Text("Sensor"); Spacer()
                Picker("Sensor", selection: $formatID) { ForEach(SensorFormat.all) { Text($0.name).tag($0.id) } }.accessibilityIdentifier("format")
            }
            .onChange(of: formatID) { pitch = format.typicalPitch }
            slider("Pixel pitch", "\(pitch.formatted(.number.precision(.fractionLength(2)))) µm", $pitch, 1...9, 0.05)
            slider("Target declination", "\(Int(declination))°", $declination, -80...80, 1)
            Text("The time is shortest at 0°, the celestial equator, where Orion’s Belt is. Leave it at 0° for wide views. The Milky Way core is at −29°.").font(.caption).foregroundStyle(Color.mist).frame(maxWidth: .infinity, alignment: .leading)
        }
        .glassCard()
        VStack(spacing: 10) {
            FactRow(label: "Field of view", value: "\(degrees(format.width)) × \(degrees(format.height))")
            FactRow(label: "Image scale", value: "\(ShutterCalculator.imageScale(pixelPitch: pitch, focalLength: focal).formatted(.number.precision(.fractionLength(1)))) ″/px")
            FactRow(label: "Crop factor", value: format.cropFactor.formatted(.number.precision(.fractionLength(2))))
            Text("On a star tracker you can expose for minutes. These limits are for a fixed tripod.").font(.caption).foregroundStyle(Color.mist).frame(maxWidth: .infinity, alignment: .leading)
        }
        .glassCard()
    }
    private func degrees(_ mm: Double) -> String { "\(ShutterCalculator.fieldOfView(mm, focalLength: focal).formatted(.number.precision(.fractionLength(1))))°" }
    private func result(_ title: LocalizedStringKey, _ seconds: Double, _ note: LocalizedStringKey, _ color: Color, _ id: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline)
            Text(ShutterCalculator.text(seconds)).font(.system(size: 44, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.5)
                .contentTransition(.numericText()).accessibilityIdentifier(id)
            Text(note).font(.caption).foregroundStyle(Color.mist)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    private func stepper(_ title: LocalizedStringKey, _ value: String, _ list: [Double], _ binding: Binding<Double>, _ id: String) -> some View {
        let i = list.indices.min { abs(list[$0] - binding.wrappedValue) < abs(list[$1] - binding.wrappedValue) } ?? 0
        return Stepper {
            HStack { Text(title); Spacer(); Text(value).font(.headline.monospacedDigit()) }
        } onIncrement: { withAnimation { binding.wrappedValue = list[min(i + 1, list.count - 1)] } } onDecrement: { withAnimation { binding.wrappedValue = list[max(i - 1, 0)] } }
            .accessibilityIdentifier(id)
    }
    private func slider(_ title: LocalizedStringKey, _ value: String, _ binding: Binding<Double>, _ range: ClosedRange<Double>, _ step: Double) -> some View {
        VStack(spacing: 4) {
            HStack { Text(title); Spacer(); Text(value).font(.headline.monospacedDigit()) }
            Slider(value: binding, in: range, step: step) { Text(title) }
        }
    }
}

private struct ConditionsView: View {
    @AppStorage("dew-temperature") private var temperature = 8.0
    @AppStorage("dew-humidity") private var humidity = 80.0
    private struct Advice: Identifiable { let id: String; let symbol: String; let title, body: LocalizedStringKey; let points: [LocalizedStringKey] }
    private let advice: [Advice] = [
        Advice(id: "place", symbol: "mappin.and.ellipse", title: "Choosing a place", body: "Distance from towns matters most, then height, then a clear horizon in the direction of your target.",
               points: ["Keep the nearest town behind you. For the Milky Way core in the north, look for a dark southern horizon", "Visit in daylight first. Check the path, the ground, the gate times and the phone signal", "Islands and headlands give dark sea horizons, but bring wind and salt", "Tell somebody where you are and when you will be back"]),
        Advice(id: "transparency", symbol: "eye", title: "Transparency", body: "How clear the air is. Haze, dust and thin cloud dim nebulae and galaxies and spread town light.",
               points: ["The best nights follow a cold front, when rain has washed the air", "A deep blue afternoon sky is a good sign. A milky one is not", "Faint targets need good transparency more than good seeing"]),
        Advice(id: "seeing", symbol: "wind", title: "Seeing", body: "How steady the air is. Poor seeing makes stars twinkle and blurs planets and small galaxies.",
               points: ["Strong twinkling high overhead means poor seeing", "Avoid roofs, car parks and valleys that give off heat", "Let the telescope cool for 30 to 60 minutes", "Wide-angle shots are not affected, so use such nights for landscapes"]),
        Advice(id: "wind", symbol: "flag.fill", title: "Wind", body: "Wind shakes long lenses long before you feel it as strong.",
               points: ["Under 15 km/h is fine for most telescopes", "Above 25 km/h stay with wide lenses and a low tripod", "Hang weight from the tripod and take off the lens strap", "A light breeze keeps dew away"]),
        Advice(id: "light", symbol: "lightbulb.fill", title: "Light pollution", body: "The Bortle scale runs from 1, a natural sky, to 9, a city centre. Each class you gain saves a lot of exposure time.",
               points: ["Going from class 6 to class 3 can give the same picture in about a tenth of the time", "Shoot your target when it is highest, because you look through less glowing air", "After midnight many lamps and shop signs go off", "Plan faint targets around the new Moon"])
    ]

    var body: some View {
        let dew = DewCalculator.dewPoint(temperature: temperature, humidity: humidity), risk = DewCalculator.risk(temperature: temperature, humidity: humidity)
        VStack(alignment: .leading, spacing: 12) {
            Label("Dew point", systemImage: "humidity.fill").font(.headline)
            HStack(alignment: .firstTextBaseline) {
                Text(degrees(dew)).font(.system(size: 40, weight: .semibold, design: .rounded)).monospacedDigit().accessibilityIdentifier("dew-point")
                Spacer()
                Text(risk == .high ? "Dew is likely" : risk == .watch ? "Dew is possible" : "Low risk").font(.headline).foregroundStyle(risk == .low ? Color.luminousCyan : .brass)
            }
            Text(risk == .high ? "Switch the heater on now. Under a clear sky glass gets colder than the air." : risk == .watch ? "Start the heater on low and check the front element every half hour." : "Keep the heater within reach, because the air cools after midnight.").font(.subheadline).foregroundStyle(Color.mist)
            row("Air temperature", degrees(temperature), $temperature, -20...35)
            row("Humidity", "\(Int(humidity))%", $humidity, 10...100)
            Text("Enter the values from your weather app or a thermometer. This app does not load weather data.").font(.caption).foregroundStyle(Color.mist)
        }
        .glassCard()
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 14, alignment: .top)], spacing: 14) {
            ForEach(advice) { a in
                VStack(alignment: .leading, spacing: 10) {
                    Label(a.title, systemImage: a.symbol).font(.headline)
                    Text(a.body).foregroundStyle(Color.mist)
                    ForEach(Array(a.points.enumerated()), id: \.offset) { _, p in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Color.luminousCyan).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                            Text(p).font(.subheadline)
                        }
                    }
                }
                .glassCard()
            }
        }
    }
    private func degrees(_ celsius: Double) -> String { Measurement(value: celsius, unit: UnitTemperature.celsius).formatted(.measurement(width: .abbreviated, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0)))) }
    private func row(_ title: LocalizedStringKey, _ value: String, _ b: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(spacing: 2) { HStack { Text(title); Spacer(); Text(value).monospacedDigit().fontWeight(.semibold) }; Slider(value: b, in: range, step: 1) { Text(title) } }
    }
}

/// The packing list. Ticks are kept on this device until you clear them.
struct KitChecklist: Codable, Equatable {
    static let key = "kit-checklist"
    struct Extra: Codable, Equatable, Identifiable { var id = UUID(); var name: String }
    var ticked: Set<String> = []
    var extras: [Extra] = []

    struct Group: Identifiable, Sendable { let id: String; let title: LocalizedStringResource; let items: [(id: String, name: LocalizedStringResource)] }
    static let groups: [Group] = [
        Group(id: "camera", title: "Camera", items: [("body", "Camera body, set to raw"), ("lens", "Lens or telescope, cleaned"), ("batteries", "Spare batteries, kept warm"), ("cards", "Empty memory cards"), ("interval", "Intervalometer")]),
        Group(id: "support", title: "Support", items: [("tripod", "Tripod and plate"), ("mount", "Tracker or mount with counterweight"), ("polar", "Polar scope or alignment tool"), ("power", "Power station and cables")]),
        Group(id: "sharp", title: "Sharp and clear", items: [("heater", "Dew heaters"), ("bahtinov", "Bahtinov mask"), ("caps", "Calibration caps and flat panel"), ("blower", "Blower and lens cloth")]),
        Group(id: "you", title: "You", items: [("headlamp", "Red headlamp"), ("clothes", "Warm layers, hat and gloves"), ("food", "Water and a hot drink"), ("map", "Offline map of the area"), ("contact", "Someone knows where you are")])
    ]
    static var count: Int { groups.reduce(0) { $0 + $1.items.count } }
    var total: Int { Self.count + extras.count }

    static func load(_ d: UserDefaults = .standard) -> KitChecklist { d.data(forKey: key).flatMap { try? JSONDecoder().decode(KitChecklist.self, from: $0) } ?? KitChecklist() }
    func save(_ d: UserDefaults = .standard) { if let data = try? JSONEncoder().encode(self) { d.set(data, forKey: Self.key) } }
    mutating func toggle(_ id: String) { if ticked.remove(id) == nil { ticked.insert(id) } }
    mutating func add(_ name: String) { let n = name.trimmingCharacters(in: .whitespacesAndNewlines); if !n.isEmpty { extras.append(Extra(name: n)) } }
    mutating func remove(_ id: UUID) { extras.removeAll { $0.id == id }; ticked.remove(id.uuidString) }
}

private struct ChecklistView: View {
    @State private var list = KitChecklist.load()
    @State private var name = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(list.ticked.count == list.total ? "Ready to go" : "\(list.ticked.count) of \(list.total) packed").font(.headline).accessibilityIdentifier("packed")
                Spacer()
                Button("Clear ticks") { withAnimation { list.ticked = [] } }.disabled(list.ticked.isEmpty).accessibilityIdentifier("clear-ticks")
            }
            ProgressView(value: Double(list.ticked.count), total: Double(max(1, list.total))).tint(.luminousCyan)
        }
        .glassCard()
        .onChange(of: list) { list.save() }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 14, alignment: .top)], spacing: 14) {
            ForEach(KitChecklist.groups) { g in
                VStack(alignment: .leading, spacing: 4) {
                    Text(g.title).font(.headline).padding(.bottom, 4)
                    ForEach(g.items, id: \.id) { i in row(i.id, Text(i.name)) }
                }
                .glassCard()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("My own items").font(.headline).padding(.bottom, 4)
                ForEach(list.extras) { e in
                    HStack {
                        row(e.id.uuidString, Text(verbatim: e.name))
                        Button { withAnimation { list.remove(e.id) } } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.accessibilityLabel("Remove \(e.name)")
                    }
                }
                HStack {
                    TextField("Add an item", text: $name).onSubmit(add).submitLabel(.done).accessibilityIdentifier("new-item")
                    Button(action: add) { Image(systemName: "plus.circle.fill").font(.title2).frame(width: 44, height: 44) }.disabled(name.isEmpty).accessibilityLabel("Add")
                }
            }
            .glassCard()
        }
    }
    private func add() { withAnimation { list.add(name) }; name = "" }
    private func row(_ id: String, _ text: Text) -> some View {
        let on = list.ticked.contains(id)
        return Button { withAnimation(.snappy) { list.toggle(id) } } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(on ? Color.luminousCyan : .mist)
                text.strikethrough(on, color: .mist).foregroundStyle(on ? Color.mist : .starlight).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityIdentifier("tick-\(id)").accessibilityAddTraits(on ? .isSelected : [])
    }
}
