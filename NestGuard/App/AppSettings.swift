//
//  AppSettings.swift
//  NestGuard
//
//  App-wide preferences exposed as an @EnvironmentObject. Every property is
//  persisted to UserDefaults the moment it changes so the app restores state
//  on the next launch. Theme + accent feed straight into the root view.
//

import SwiftUI
import Combine

final class AppSettings: ObservableObject {

    private let defaults = UserDefaults.standard

    // MARK: Keys
    private enum Key {
        static let theme = "pref.theme"
        static let units = "pref.units"
        static let accent = "pref.accent"
        static let haptics = "pref.haptics"
        static let notifications = "pref.notifications"
        static let currency = "pref.currency"
        static let showColorTags = "pref.showColorTags"
    }

    // MARK: Published preferences

    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }
    @Published var units: UnitSystem {
        didSet { defaults.set(units.rawValue, forKey: Key.units) }
    }
    @Published var accent: AccentChoice {
        didSet { defaults.set(accent.rawValue, forKey: Key.accent) }
    }
    @Published var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Key.haptics) }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Key.notifications) }
    }
    @Published var currencySymbol: String {
        didSet { defaults.set(currencySymbol, forKey: Key.currency) }
    }
    @Published var showColorTags: Bool {
        didSet { defaults.set(showColorTags, forKey: Key.showColorTags) }
    }

    init() {
        self.theme = AppTheme(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .system
        self.units = UnitSystem(rawValue: defaults.string(forKey: Key.units) ?? "") ?? .metric
        self.accent = AccentChoice(rawValue: defaults.string(forKey: Key.accent) ?? "") ?? .meadow
        self.hapticsEnabled = defaults.object(forKey: Key.haptics) as? Bool ?? true
        self.notificationsEnabled = defaults.object(forKey: Key.notifications) as? Bool ?? false
        self.currencySymbol = defaults.string(forKey: Key.currency) ?? "$"
        self.showColorTags = defaults.object(forKey: Key.showColorTags) as? Bool ?? true
    }

    // MARK: Derived helpers

    var accentColor: Color { accent.color }

    // Temperature: models store Celsius; convert for display only.
    func displayTemperature(_ celsius: Double) -> Double {
        units == .metric ? celsius : celsius * 9.0 / 5.0 + 32.0
    }
    func storeTemperature(fromDisplay value: Double) -> Double {
        units == .metric ? value : (value - 32.0) * 5.0 / 9.0
    }
    var temperatureUnit: String { units == .metric ? "°C" : "°F" }

    // Weight: models store kilograms.
    func displayWeight(_ kg: Double) -> Double {
        units == .metric ? kg : kg * 2.2046226
    }
    var weightUnit: String { units == .metric ? "kg" : "lb" }

    // Length: models store meters.
    func displayLength(_ meters: Double) -> Double {
        units == .metric ? meters : meters * 3.2808399
    }
    var lengthUnit: String { units == .metric ? "m" : "ft" }

    func money(_ value: Double) -> String {
        let n = NumberFormatter()
        n.numberStyle = .decimal
        n.maximumFractionDigits = 2
        n.minimumFractionDigits = value.rounded() == value ? 0 : 2
        let str = n.string(from: NSNumber(value: value)) ?? "\(value)"
        return "\(currencySymbol)\(str)"
    }

    /// Light haptic used across taps when enabled.
    func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticsEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    func success() {
        guard hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Pass a `DataStore.confirmSave` result through: the success haptic fires
    /// only for a write that actually reached disk, and the toast text is
    /// forwarded unchanged (nil on failure, so nothing is confirmed).
    func confirm(_ savedMessage: String?) -> String? {
        if savedMessage != nil { success() }
        return savedMessage
    }
}
