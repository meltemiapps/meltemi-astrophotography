// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI

struct GearGuideView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("gear-level") private var levelName = ""
    @State private var category: GearCategory?
    @State private var search = ""
    private let repository = GearRepository()

    private var level: SkillLevel? { SkillLevel(rawValue: levelName) }

    var body: some View {
        Screen("Gear Guide") {
            Picker("Skill level", selection: $levelName) {
                Text("All").tag("")
                ForEach(SkillLevel.allCases) { Text($0.title).tag($0.rawValue) }
            }
            .pickerStyle(.segmented).accessibilityIdentifier("level")
            .navigationDestination(for: GearItem.self) { GearDetailView(item: $0, repository: repository) }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Camera, focal length or target")
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    chip(nil, String(localized: "Everything"), "square.grid.2x2.fill")
                    ForEach(GearCategory.allCases) { chip($0, $0.title, $0.symbol) }
                }
                .padding(2)
            }
            .scrollIndicators(.hidden).scrollClipDisabled()
            let items = repository.filter(level: level, category: category, search: search)
            if items.isEmpty {
                ContentUnavailableView("Nothing matches", systemImage: "magnifyingglass", description: Text("Try another level, category or word.")).glassCard()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 14, alignment: .top)], spacing: 14) {
                ForEach(items) { item in
                    NavigationLink(value: item) { GearRow(item: item) }.buttonStyle(.plain).accessibilityIdentifier("gear-\(item.id)")
                }
            }
            Text("These are independent picks. Nobody paid to be listed, and there are no shop links. Check the maker’s page before you buy, because models change.")
                .font(.caption).foregroundStyle(Color.mist)
        }
    }

    private func chip(_ c: GearCategory?, _ title: String, _ symbol: String) -> some View {
        Button { withAnimation { category = c } } label: {
            Label(title, systemImage: symbol).font(.subheadline.weight(.medium)).padding(.horizontal, 14).frame(minHeight: 44).glassPill(selected: category == c)
        }
        .accessibilityIdentifier("category-\(c?.rawValue ?? "all")").accessibilityAddTraits(category == c ? .isSelected : [])
    }
}

private struct GearRow: View {
    let item: GearItem
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: item.category.symbol).font(.title3).foregroundStyle(Color.luminousCyan).frame(width: 30).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.headline)
                Text(item.headline).font(.subheadline).foregroundStyle(Color.mist)
                Text(item.specs.prefix(2).map { "\($0.label): \($0.value)" }.joined(separator: "\n")).font(.caption).foregroundStyle(Color.luminousCyan)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.mist).accessibilityHidden(true)
        }
        .glassCard().contentShape(.rect)
    }
}

struct GearDetailView: View {
    let item: GearItem
    let repository: GearRepository
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(item.category.title, systemImage: item.category.symbol).font(.subheadline).foregroundStyle(Color.luminousCyan)
                    Text(item.name).font(.system(.title, design: .rounded).weight(.semibold))
                    Text(item.headline).foregroundStyle(Color.mist)
                    HStack { ForEach(item.levels) { Text($0.title).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 5).background(Color.midAegean, in: .capsule) } }
                }
                VStack(spacing: 10) { ForEach(item.specs, id: \.label) { FactRow(label: LocalizedStringKey($0.label), value: $0.value) } }.glassCard()
                VStack(alignment: .leading, spacing: 8) { Text("Why it is recommended").font(.headline); Text(item.why) }.glassCard()
                VStack(alignment: .leading, spacing: 8) { Text("Good to know").font(.headline).foregroundStyle(Color.brass); Text(item.note) }.glassCard()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Best for").font(.headline)
                    ForEach(item.targets, id: \.self) { Label($0, systemImage: "star.fill").font(.subheadline) }
                }
                .glassCard()
                let partners = item.goesWith.compactMap(repository.item)
                if !partners.isEmpty {
                    SectionTitle(text: "Goes well with")
                    ForEach(partners) { p in NavigationLink(value: p) { GearRow(item: p) }.buttonStyle(.plain) }
                }
            }
            .padding(16).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background { NightBackground() }.foregroundStyle(Color.starlight)
        .navigationTitle(item.name).navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("gear-detail")
    }
}
