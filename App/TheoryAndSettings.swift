// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AVFoundation
import SwiftUI

/// Plays an alarm sound in the editor.
@MainActor
final class SoundPreview {
    private var player: AVAudioPlayer?
    func play(_ sound: AlarmSound) {
        guard let name = sound.fileName, let url = Bundle.main.url(forResource: name, withExtension: nil) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
    }
    func stop() { player?.stop(); player = nil }
}

struct TheoryView: View {
    private let modules = TheoryModule.load()
    @AppStorage("theory-read") private var read = ""
    @State private var open: String?

    var body: some View {
        Screen("Theory") {
            Text("Five short lessons, from the first exposure to the finished picture. They work without a connection.").foregroundStyle(Color.mist).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(modules) { m in module(m) }
        }
    }

    private var done: Set<String> { Set(read.split(separator: ",").map(String.init)) }
    private func toggleDone(_ id: String) {
        var s = done
        if s.remove(id) == nil { s.insert(id) }
        read = s.sorted().joined(separator: ",")
    }

    private func module(_ m: TheoryModule) -> some View {
        let isOpen = open == m.id
        return VStack(alignment: .leading, spacing: 16) {
            Button { withAnimation(.snappy) { open = isOpen ? nil : m.id } } label: {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: m.symbol).font(.title2).foregroundStyle(Color.luminousCyan).frame(width: 32).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(m.title).font(.headline)
                        Text(m.summary).font(.subheadline).foregroundStyle(Color.mist)
                        Text(done.contains(m.id) ? "Read" : "\(m.minutes) min").font(.caption.weight(.semibold)).foregroundStyle(Color.luminousCyan)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(isOpen ? 180 : 0)).foregroundStyle(Color.mist).accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityIdentifier("theory-\(m.id)").accessibilityValue(isOpen ? Text("Open") : Text("Closed"))
            if isOpen {
                ForEach(m.sections, id: \.heading) { s in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.heading).font(.headline).foregroundStyle(Color.luminousCyan).accessibilityAddTraits(.isHeader)
                        Text(s.body).lineSpacing(3)
                        ForEach(s.points, id: \.self) { p in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Circle().fill(Color.brass).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                                Text(p).font(.subheadline)
                            }
                        }
                    }
                    .frame(maxWidth: 700, alignment: .leading)
                }
                Text(m.remember).font(.callout.weight(.medium)).foregroundStyle(Color.brass).accessibilityIdentifier("remember-\(m.id)")
                Button { withAnimation { toggleDone(m.id) } } label: { Label(done.contains(m.id) ? "Mark as not read" : "Mark as read", systemImage: "checkmark.circle") }
                    .buttonStyle(GlassButtonStyle(prominent: !done.contains(m.id)))
            }
        }
        .glassCard()
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    static let sourceURL = URL(string: "https://github.com/meltemiapps/meltemi-astrophotography")!
    private var version: String {
        let i = Bundle.main.infoDictionary ?? [:]
        return "\(i["CFBundleShortVersionString"] as? String ?? "") (\(i["CFBundleVersion"] as? String ?? ""))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        LogoView(size: 72)
                        VStack(alignment: .leading, spacing: 2) { Text("Meltemi Astrophotography").font(.title3.weight(.semibold)); Text("Version \(version)").font(.subheadline).foregroundStyle(Color.mist); Text("Meltemi Apps Ltd").font(.subheadline).foregroundStyle(Color.mist) }
                    }
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section {
                    Toggle("Red light mode", isOn: Binding(get: { model.state.nightVision }, set: { model.setNightVision($0) })).accessibilityIdentifier("red-toggle")
                } footer: { Text("Turns the app, its widgets and the watch app dim red, so your eyes stay used to the dark. Lower the screen brightness as well.") }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section("Privacy") {
                    Text("No tracking, no analytics, no accounts and no servers of ours. Your places, alarms and checklist stay on your devices.")
                    Text("The map pictures come from Apple Maps, so Apple receives the area you look at. Everything else works without a connection.")
                    Link("Privacy policy", destination: URL(string: "https://www.meltemiapps.co.uk/privacy")!)
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section("Licence and source code") {
                    Text("Meltemi Astrophotography is free software under the GNU General Public License, version 3 or later. You may use, study, share and change it.")
                    NavigationLink("Read the licence") { LicenceView() }.accessibilityIdentifier("licence")
                    Link("Source code on GitHub", destination: Self.sourceURL)
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
                Section("About the numbers") {
                    Text("Sun, Moon and Milky Way times are calculated on this device with the formulas of Jean Meeus. Expect them to be right within about a minute for a flat horizon. Mountains, weather and haze are not included.")
                }
                .listRowBackground(Color.aegeanTrench.opacity(0.7))
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.accessibilityIdentifier("close-settings") } }
        }
    }
}

private struct LicenceView: View {
    @State private var paragraphs: [String] = []
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(Array(paragraphs.enumerated()), id: \.offset) { Text(verbatim: $0.element).font(.footnote).frame(maxWidth: .infinity, alignment: .leading) }
            }
            .padding(16).textSelection(.enabled)
        }
        .background { NightBackground(starCount: 0) }
        .navigationTitle("GNU GPL version 3")
        .task {
            guard let url = Bundle.main.url(forResource: "LICENSE", withExtension: nil), let text = try? String(contentsOf: url, encoding: .utf8) else { return }
            paragraphs = text.components(separatedBy: "\n\n").map { $0.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ") }.filter { !$0.isEmpty }
        }
    }
}
