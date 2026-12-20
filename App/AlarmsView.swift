// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import UIKit

struct AlarmsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var editing: ShootAlarm?
    @State private var isDenied = false

    var body: some View {
        Screen("Alarms") {
            if isDenied {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Notifications are off", systemImage: "bell.slash.fill").font(.headline).foregroundStyle(Color.brass)
                    Text("Alarms cannot ring until you allow notifications for Meltemi Astro.").font(.subheadline)
                    Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }.buttonStyle(GlassButtonStyle())
                }
                .glassCard()
            }
            if model.alarms.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "alarm").font(.system(size: 44)).foregroundStyle(Color.luminousCyan).accessibilityHidden(true)
                    Text("No alarms yet").font(.title3.weight(.semibold))
                    Text("Pick an event below. The time comes from tonight’s sky at \(model.site.displayName).").multilineTextAlignment(.center).foregroundStyle(Color.mist)
                }
                .frame(maxWidth: .infinity).glassCard(padding: 24)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 14)], spacing: 14) { ForEach(model.alarms) { row($0) } }
            }
            SectionTitle(text: "Add a reminder")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 10)], spacing: 10) {
                ForEach(AlarmKind.allCases) { kind in
                    Button { editing = new(kind) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: kind.symbol).foregroundStyle(Color.luminousCyan).frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title).font(.headline)
                                Text(hint(kind)).font(.subheadline).foregroundStyle(Color.mist)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(Color.luminousCyan)
                        }
                        .glassCard(padding: 14, radius: 20).contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("add-\(kind.rawValue)")
                }
            }
            Text("Alarms are notifications on this device. They stay quiet when the iPhone is in Silent mode, so leave the ringer on for a night shoot. Nightly alarms are planned one week ahead: open the app once a week to keep them going.")
                .font(.caption).foregroundStyle(Color.mist)
        }
        .sheet(item: $editing) { a in AlarmEditor(alarm: a, isNew: !model.alarms.contains { $0.id == a.id }).nightSheet(model) }
        .task(id: model.alarms) { isDenied = await AlarmScheduler.isDenied() }
    }

    private func new(_ kind: AlarmKind) -> ShootAlarm { ShootAlarm(kind: kind, date: AppModel.suggestedDate(kind, at: model.site), followsSky: kind.followsSky) }
    private func hint(_ kind: AlarmKind) -> String {
        guard kind.followsSky else { return String(localized: "Any time you like") }
        guard let d = ShootAlarm(kind: kind, repeats: .nightly).next(after: model.now, at: model.site) else { return String(localized: "Does not happen here this week") }
        return String(localized: "Next: \(SkyFormat.day(d, model.zone)), \(SkyFormat.time(d, model.zone))")
    }

    private func row(_ a: ShootAlarm) -> some View {
        let next = a.next(after: model.now, at: model.site)
        return HStack(spacing: 12) {
            Button { editing = a } label: {
                HStack(spacing: 14) {
                    Image(systemName: a.kind.symbol).font(.title3).foregroundStyle(a.isEnabled ? Color.luminousCyan : Color.mist).frame(width: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(SkyFormat.time(next ?? a.date - Double(a.leadMinutes) * 60, model.zone)).font(.system(.title, design: .rounded).weight(.semibold)).monospacedDigit()
                        Text(a.title).font(.subheadline)
                        Text(status(a, next)).font(.caption).foregroundStyle(Color.mist)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityIdentifier("alarm-\(a.kind.rawValue)")
            Toggle(a.title, isOn: Binding(get: { a.isEnabled }, set: { model.setAlarm(a.id, enabled: $0) })).labelsHidden()
                .accessibilityIdentifier("toggle-\(a.kind.rawValue)")
        }
        .opacity(a.isEnabled ? 1 : 0.65).glassCard()
        .contextMenu { Button("Delete", systemImage: "trash", role: .destructive) { model.deleteAlarm(a.id) } }
    }
    private func status(_ a: ShootAlarm, _ next: Date?) -> String {
        guard a.isEnabled else { return String(localized: "Off") }
        guard let next else { return a.repeats == .once ? String(localized: "Passed") : String(localized: "Does not happen here this week") }
        let day = SkyFormat.day(next, model.zone)
        return a.repeats == .nightly ? String(localized: "Every night, next \(day)") : day
    }
}

struct AlarmEditor: View {
    @State var alarm: ShootAlarm
    let isNew: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var watchMessage: LocalizedStringKey?
    @State private var tapped = 0
    @State private var player = SoundPreview()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Event", selection: $alarm.kind) { ForEach(AlarmKind.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) } }
                    TextField("Your own title", text: $alarm.label).accessibilityIdentifier("alarm-label")
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section {
                    if alarm.kind.followsSky { Toggle("Take the time from the sky", isOn: $alarm.followsSky).accessibilityIdentifier("follow-sky") }
                    if alarm.followsSky && alarm.kind.followsSky {
                        if let d = skyDate { LabeledContent("Time", value: "\(SkyFormat.day(d, model.zone)), \(SkyFormat.time(d, model.zone))") }
                        else { Text("This does not happen at \(model.site.displayName) this week. Switch off the sky time to choose your own.").foregroundStyle(Color.brass) }
                    } else {
                        DatePicker("Time", selection: $alarm.date, displayedComponents: alarm.repeats == .nightly ? .hourAndMinute : [.date, .hourAndMinute])
                            .environment(\.timeZone, model.zone)
                    }
                    Picker("Repeat", selection: $alarm.repeats) { Text("Once").tag(ShootAlarm.Repeat.once); Text("Every night").tag(ShootAlarm.Repeat.nightly) }
                    Picker("Remind me", selection: $alarm.leadMinutes) {
                        Text("At the time").tag(0)
                        ForEach([5, 10, 15, 30, 60, 120], id: \.self) { Text("\($0) min before").tag($0) }
                    }
                } footer: { Text("Times are in \(model.zone.localizedName(for: .generic, locale: .current) ?? model.zone.identifier).") }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section {
                    Picker("Sound", selection: $alarm.sound) { ForEach(AlarmSound.allCases) { Text($0.title).tag($0) } }
                    Button("Play sound", systemImage: "speaker.wave.2.fill") { player.play(alarm.sound) }.disabled(alarm.sound.fileName == nil)
                    Button("Feel it on Apple Watch", systemImage: "applewatch.radiowaves.left.and.right") {
                        tapped += 1
                        watchMessage = model.previewHaptic() ? "Sent to your watch." : "Open Meltemi Astro on your watch first. The iPhone vibrated instead."
                    }
                    if let watchMessage { Text(watchMessage).font(.caption).foregroundStyle(Color.mist) }
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                if !isNew {
                    Section { Button("Delete alarm", systemImage: "trash", role: .destructive) { model.deleteAlarm(alarm.id); dismiss() }.accessibilityIdentifier("delete-alarm") }
                        .listRowBackground(Color.aegeanTrench.opacity(0.7))
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle(isNew ? "New reminder" : "Edit reminder").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(!canSave).accessibilityIdentifier("save-alarm") }
            }
            .sensoryFeedback(.warning, trigger: tapped)
            .onDisappear { player.stop() }
        }
    }

    private var skyDate: Date? {
        ShootAlarm(kind: alarm.kind, repeats: .nightly, leadMinutes: alarm.leadMinutes).next(after: model.now, at: model.site).map { $0 + Double(alarm.leadMinutes) * 60 }
    }
    private var usesSky: Bool { alarm.followsSky && alarm.kind.followsSky }
    private var canSave: Bool { usesSky ? skyDate != nil : alarm.repeats == .nightly || alarm.date - Double(alarm.leadMinutes) * 60 > model.now }
    private func save() {
        if usesSky, let d = skyDate { alarm.date = d }
        alarm.isEnabled = true
        model.save(alarm)
        if !ProcessInfo.processInfo.arguments.contains("-uitest") { Task { if await AlarmScheduler.askPermission() { model.refresh() } } }
        dismiss()
    }
}
