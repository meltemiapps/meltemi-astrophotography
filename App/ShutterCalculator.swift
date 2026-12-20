// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

struct SensorFormat: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let width, height: Double        // millimetres
    let typicalPitch: Double         // micrometres
    var cropFactor: Double { (36 * 36 + 24 * 24).squareRoot() / (width * width + height * height).squareRoot() }

    static let all: [SensorFormat] = [
        SensorFormat(id: "medium", name: String(localized: "Medium format 44 × 33"), width: 43.8, height: 32.9, typicalPitch: 3.8),
        SensorFormat(id: "full", name: String(localized: "Full frame"), width: 36, height: 24, typicalPitch: 5.9),
        SensorFormat(id: "apsc", name: String(localized: "APS-C (1.5×)"), width: 23.5, height: 15.6, typicalPitch: 3.8),
        SensorFormat(id: "canon", name: String(localized: "APS-C Canon (1.6×)"), width: 22.3, height: 14.9, typicalPitch: 3.7),
        SensorFormat(id: "mft", name: String(localized: "Micro Four Thirds"), width: 17.3, height: 13, typicalPitch: 3.3),
        SensorFormat(id: "oneinch", name: String(localized: "1-inch square (IMX533)"), width: 11.31, height: 11.31, typicalPitch: 3.76),
        SensorFormat(id: "imx585", name: String(localized: "1/1.2-inch (IMX585)"), width: 11.2, height: 6.3, typicalPitch: 2.9)
    ]
    static let fullFrame = all[1]
}

/// Longest exposures before stars turn into trails, and what the lens sees.
enum ShutterCalculator {
    /// 500 rule: 500 / (crop factor × focal length). Easy to remember and generous on modern sensors.
    static func rule500(focalLength: Double, cropFactor: Double) -> Double? {
        guard focalLength > 0, cropFactor > 0 else { return nil }
        return 500 / (cropFactor * focalLength)
    }
    /// NPF rule by Frédéric Michaud, in its common form: (35 × N + 30 × p) / (f × cos δ).
    /// N is the f-number, p the pixel pitch in micrometres, f the focal length in millimetres and δ the declination of the target.
    static func npf(aperture: Double, pixelPitch: Double, focalLength: Double, declination: Double = 0) -> Double? {
        guard focalLength > 0, aperture > 0, pixelPitch > 0, abs(declination) < 90 else { return nil }
        return (35 * aperture + 30 * pixelPitch) / (focalLength * cos(declination * .pi / 180))
    }
    /// Field of view in degrees.
    static func fieldOfView(_ millimetres: Double, focalLength: Double) -> Double { 2 * atan(millimetres / (2 * focalLength)) * 180 / .pi }
    /// Image scale in arcseconds per pixel.
    static func imageScale(pixelPitch: Double, focalLength: Double) -> Double { 206.265 * pixelPitch / focalLength }

    static func text(_ seconds: Double) -> String {
        seconds >= 10 ? "\(Int(seconds.rounded(.down))) s" : seconds.formatted(.number.precision(.fractionLength(1)).rounded(rule: .down)) + " s"
    }
}

enum DewCalculator {
    /// Dew point in °C by the Magnus formula.
    static func dewPoint(temperature t: Double, humidity: Double) -> Double {
        let g = log(max(1, min(100, humidity)) / 100) + 17.625 * t / (243.04 + t)
        return 243.04 * g / (17.625 - g)
    }
    enum Risk: Equatable { case low, watch, high }
    /// Glass under a clear sky cools a few degrees below the air.
    static func risk(temperature: Double, humidity: Double) -> Risk {
        let gap = temperature - dewPoint(temperature: temperature, humidity: humidity)
        return gap < 3 ? .high : gap < 6 ? .watch : .low
    }
}
