// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

enum SkillLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case amateur, enthusiast, pro
    var id: String { rawValue }
    var title: String {
        switch self {
        case .amateur: String(localized: "Amateur")
        case .enthusiast: String(localized: "Enthusiast")
        case .pro: String(localized: "Pro")
        }
    }
}

enum GearCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case camera, lens, telescope, mount, kit
    var id: String { rawValue }
    var title: String {
        switch self {
        case .camera: String(localized: "Cameras")
        case .lens: String(localized: "Lenses")
        case .telescope: String(localized: "Telescopes")
        case .mount: String(localized: "Trackers and mounts")
        case .kit: String(localized: "Companion kit")
        }
    }
    var symbol: String {
        switch self {
        case .camera: "camera.fill"
        case .lens: "camera.aperture"
        case .telescope: "scope"
        case .mount: "gyroscope"
        case .kit: "backpack.fill"
        }
    }
}

struct GearItem: Codable, Identifiable, Hashable, Sendable {
    struct Spec: Codable, Hashable, Sendable { var label: String; var value: String }
    var id: String
    var name: String
    var category: GearCategory
    var levels: [SkillLevel]
    var headline: String
    var specs: [Spec]
    var targets: [String]
    var why: String
    var note: String
    var goesWith: [String]
}

/// Reads the gear list that ships inside the app.
struct GearRepository: Sendable {
    let items: [GearItem]

    init(items: [GearItem]) { self.items = items }
    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "gear_catalog", withExtension: "json"), let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([GearItem].self, from: data) else { items = []; return }
        items = list
    }

    func filter(level: SkillLevel? = nil, category: GearCategory? = nil, search: String = "") -> [GearItem] {
        let words = search.split(separator: " ")
        return items.filter { i in
            (level == nil || i.levels.contains(level!)) && (category == nil || i.category == category)
                && words.allSatisfy { w in
                    ([i.name, i.headline] + i.targets + i.specs.map(\.value)).contains { $0.range(of: w, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
                }
        }
    }
    func item(_ id: String) -> GearItem? { items.first { $0.id == id } }
}

struct TheoryModule: Codable, Identifiable, Hashable, Sendable {
    struct Section: Codable, Hashable, Sendable { var heading: String; var body: String; var points: [String] }
    var id: String
    var title: String
    var symbol: String
    var summary: String
    var minutes: Int
    var sections: [Section]
    var remember: String

    static func load(_ bundle: Bundle = .main) -> [TheoryModule] {
        guard let url = bundle.url(forResource: "theory", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([TheoryModule].self, from: data)) ?? []
    }
}
