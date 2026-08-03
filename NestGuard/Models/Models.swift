//
//  Models.swift
//  NestGuard
//
//  All persisted data models and supporting enums.
//  Everything is Codable so the DataStore can serialize to JSON on device.
//

import Foundation
import SwiftUI

// MARK: - App preference enums

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.stars.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

enum UnitSystem: String, Codable, CaseIterable, Identifiable {
    case metric, imperial
    var id: String { rawValue }
    var label: String { self == .metric ? "Metric (kg, °C, m)" : "Imperial (lb, °F, ft)" }
    var shortLabel: String { self == .metric ? "Metric" : "Imperial" }
}

/// Accent palette options the user can switch between in Settings.
enum AccentChoice: String, Codable, CaseIterable, Identifiable {
    case meadow, clay, sky, sunflower, berry
    var id: String { rawValue }
    var label: String {
        switch self {
        case .meadow:    return "Meadow"
        case .clay:      return "Clay"
        case .sky:       return "Sky"
        case .sunflower: return "Sunflower"
        case .berry:     return "Berry"
        }
    }
    var hex: String {
        switch self {
        case .meadow:    return "4C8C5A"
        case .clay:      return "C97B4A"
        case .sky:       return "3E8EA8"
        case .sunflower: return "E0A92E"
        case .berry:     return "9B4D6E"
        }
    }
    var color: Color { Color(hex: hex) }
}

// MARK: - Zones

enum ZoneKind: String, Codable, CaseIterable, Identifiable {
    case coop, yard, aviary, transit, quarantine, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .coop:       return "Coop"
        case .yard:       return "Yard"
        case .aviary:     return "Aviary"
        case .transit:    return "Transit Area"
        case .quarantine: return "Quarantine"
        case .other:      return "Other"
        }
    }
    var symbol: String {
        switch self {
        case .coop:       return "house.fill"
        case .yard:       return "leaf.fill"
        case .aviary:     return "bird.fill"
        case .transit:    return "shippingbox.fill"
        case .quarantine: return "cross.case.fill"
        case .other:      return "mappin.circle.fill"
        }
    }
}

struct Zone: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var kind: ZoneKind = .coop
    var order: Int = 0
    var note: String = ""
    var colorHex: String = "4C8C5A"

    var color: Color { Color(hex: colorHex) }
}

// MARK: - Bird groups

enum BirdType: String, Codable, CaseIterable, Identifiable {
    case hen, rooster, chick, duck, turkey, quail, other
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .chick: return "bird"
        default:     return "bird.fill"
        }
    }
}

struct BirdGroup: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var type: BirdType = .hen
    var count: Int = 0
    var zoneID: UUID? = nil
    var colorHex: String = "E0A92E"
    var note: String = ""

    var color: Color { Color(hex: colorHex) }
}

// MARK: - General care log (Quick Add feeds this journal)

enum CareKind: String, Codable, CaseIterable, Identifiable {
    case feeding, water, cleaning, move, observation, note, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .feeding:     return "Feeding"
        case .water:       return "Water Check"
        case .cleaning:    return "Cleaning"
        case .move:        return "Move / Transfer"
        case .observation: return "Observation"
        case .note:        return "Note"
        case .other:       return "Other"
        }
    }
    var symbol: String {
        switch self {
        case .feeding:     return "fork.knife"
        case .water:       return "drop.fill"
        case .cleaning:    return "sparkles"
        case .move:        return "arrow.left.arrow.right"
        case .observation: return "eye.fill"
        case .note:        return "note.text"
        case .other:       return "circle.grid.cross.fill"
        }
    }
    var hex: String {
        switch self {
        case .feeding:     return "E0A92E"
        case .water:       return "3E8EA8"
        case .cleaning:    return "4C8C5A"
        case .move:        return "C97B4A"
        case .observation: return "9B4D6E"
        case .note:        return "6B7A8F"
        case .other:       return "8A8F98"
        }
    }
    var color: Color { Color(hex: hex) }
}

struct CareLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var kind: CareKind = .feeding
    var zoneID: UUID? = nil
    var groupID: UUID? = nil
    var detail: String = ""
    var quantity: Double? = nil
}

// MARK: - Water & heat log

enum VentLevel: String, Codable, CaseIterable, Identifiable {
    case poor, fair, good
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var hex: String {
        switch self {
        case .poor: return "C0504D"
        case .fair: return "E0A92E"
        case .good: return "4C8C5A"
        }
    }
    var color: Color { Color(hex: hex) }
}

struct WaterLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var zoneID: UUID? = nil
    var waterOK: Bool = true
    /// Always stored in Celsius; converted for display when imperial is selected.
    var temperatureC: Double = 18
    var ventilation: VentLevel = .good
    var drinkerCondition: String = "Clean"
    var note: String = ""
    var isAlert: Bool = false
}

// MARK: - Health observation

enum ObsLevel: String, Codable, CaseIterable, Identifiable {
    case low, normal, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    /// For appetite/activity, "normal" is good and extremes deserve attention.
    var isConcern: Bool { self == .low }
}

struct HealthObservation: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var groupID: UUID? = nil
    var zoneID: UUID? = nil
    var activity: ObsLevel = .normal
    var appetite: ObsLevel = .normal
    var appearance: String = "Normal"
    var symptom: String = ""
    var flagged: Bool = false
}

// MARK: - Cleaning schedule

enum CleanKind: String, Codable, CaseIterable, Identifiable {
    case litter, sanitize, deepClean, drinkers
    var id: String { rawValue }
    var label: String {
        switch self {
        case .litter:    return "Replace Litter"
        case .sanitize:  return "Sanitize"
        case .deepClean: return "Deep Clean"
        case .drinkers:  return "Clean Drinkers"
        }
    }
    var symbol: String {
        switch self {
        case .litter:    return "square.stack.3d.up.fill"
        case .sanitize:  return "bubbles.and.sparkles"
        case .deepClean: return "sparkles"
        case .drinkers:  return "drop.triangle.fill"
        }
    }
}

struct CleaningTask: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = ""
    var kind: CleanKind = .litter
    var zoneID: UUID? = nil
    var dueDate: Date = Date()
    var done: Bool = false
    var completedDate: Date? = nil
    /// 0 means no recurrence. Otherwise re-schedules this many days after completion.
    var recurrenceDays: Int = 7

    var isOverdue: Bool { !done && dueDate < Calendar.current.startOfDay(for: Date()) }
}

// MARK: - Routes

struct CareRoute: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = ""
    var zoneOrder: [UUID] = []
    var minutesPerStop: Int = 5
    var note: String = ""

    var estimatedMinutes: Int { zoneOrder.count * minutesPerStop }
}

// MARK: - Transport

struct Crate: Identifiable, Codable, Hashable {
    var id = UUID()
    var label: String = "Crate"
    var birdCount: Int = 0
    var hasWater: Bool = false
    var loaded: Bool = false
}

struct TransportPlan: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = ""
    var departure: Date = Date()
    var stops: String = ""
    var crates: [Crate] = []
    var note: String = ""
    var confirmed: Bool = false

    var totalBirds: Int { crates.reduce(0) { $0 + $1.birdCount } }
    var loadedCount: Int { crates.filter { $0.loaded }.count }
}

// MARK: - Inventory

enum StockUnit: String, Codable, CaseIterable, Identifiable {
    case kg, g, lb, units, liters, bags
    var id: String { rawValue }
    var label: String { rawValue }
}

enum ItemCategory: String, Codable, CaseIterable, Identifiable {
    case feed, bedding, supplement, hardware, drinker, other
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .feed:       return "leaf.fill"
        case .bedding:    return "square.stack.3d.up.fill"
        case .supplement: return "pills.fill"
        case .hardware:   return "wrench.and.screwdriver.fill"
        case .drinker:    return "drop.fill"
        case .other:      return "shippingbox.fill"
        }
    }
}

struct InventoryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = ""
    var category: ItemCategory = .feed
    var quantity: Double = 0
    var unit: StockUnit = .kg
    var minLevel: Double = 0
    var note: String = ""

    var isLow: Bool { quantity <= minLevel }
}

// MARK: - Costs

enum CostCategory: String, Codable, CaseIterable, Identifiable {
    case feed, bedding, equipment, vet, supplies, other
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .feed:      return "leaf.fill"
        case .bedding:   return "square.stack.3d.up.fill"
        case .equipment: return "wrench.and.screwdriver.fill"
        case .vet:       return "cross.case.fill"
        case .supplies:  return "shippingbox.fill"
        case .other:     return "tag.fill"
        }
    }
    var hex: String {
        switch self {
        case .feed:      return "E0A92E"
        case .bedding:   return "C97B4A"
        case .equipment: return "6B7A8F"
        case .vet:       return "C0504D"
        case .supplies:  return "3E8EA8"
        case .other:     return "8A8F98"
        }
    }
    var color: Color { Color(hex: hex) }
}

struct CostEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var category: CostCategory = .feed
    var amount: Double = 0
    var groupID: UUID? = nil
    var note: String = ""
}

// MARK: - Tasks

enum TaskPriority: Int, Codable, CaseIterable, Identifiable {
    case low = 0, normal = 1, high = 2
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .low:    return "Low"
        case .normal: return "Normal"
        case .high:   return "High"
        }
    }
    var hex: String {
        switch self {
        case .low:    return "6B7A8F"
        case .normal: return "3E8EA8"
        case .high:   return "C0504D"
        }
    }
    var color: Color { Color(hex: hex) }
}

struct FarmTask: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = ""
    var priority: TaskPriority = .normal
    var dueDate: Date? = nil
    var zoneID: UUID? = nil
    var done: Bool = false
    var note: String = ""
}

// MARK: - Reminders

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case morning, evening, transport, cleaning, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .morning:   return "Morning Round"
        case .evening:   return "Evening Round"
        case .transport: return "Transport"
        case .cleaning:  return "Cleaning"
        case .custom:    return "Custom"
        }
    }
    var symbol: String {
        switch self {
        case .morning:   return "sunrise.fill"
        case .evening:   return "sunset.fill"
        case .transport: return "shippingbox.fill"
        case .cleaning:  return "sparkles"
        case .custom:    return "bell.fill"
        }
    }
    /// Which tab the reminder should route the user toward.
    var route: AppRoute {
        switch self {
        case .morning:   return .checklist
        case .evening:   return .dailyReview
        case .transport: return .transport
        case .cleaning:  return .cleaning
        case .custom:    return .dashboard
        }
    }
}

struct Reminder: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = ""
    var kind: ReminderKind = .morning
    var hour: Int = 7
    var minute: Int = 0
    var enabled: Bool = true

    var timeString: String {
        String(format: "%02d:%02d", hour, minute)
    }
    /// Stable identifier used for the scheduled UNNotificationRequest.
    var notificationID: String { "nestguard.reminder.\(id.uuidString)" }
}

// MARK: - Structured notes

struct FarmNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var title: String = ""
    var body: String = ""
    var zoneID: UUID? = nil
    var groupID: UUID? = nil
    var tag: String = ""
}

// MARK: - Photo notes

struct PhotoNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var caption: String = ""
    var fileName: String = ""
    var zoneID: UUID? = nil
    /// Normalized marker position (0...1) inside the image.
    var markerX: Double = 0.5
    var markerY: Double = 0.5
    var hasMarker: Bool = false
}

// MARK: - Daily care checklist

enum CheckPeriod: String, Codable, CaseIterable, Identifiable {
    case morning, evening
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String { self == .morning ? "sunrise.fill" : "sunset.fill" }
}

/// Fixed set of daily care items. Completion is tracked in DataStore.checklistState.
struct ChecklistItemDef: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String

    static let all: [ChecklistItemDef] = [
        .init(id: "feed",    title: "Feed birds",         symbol: "fork.knife"),
        .init(id: "water",   title: "Fresh water",        symbol: "drop.fill"),
        .init(id: "doors",   title: "Check coop doors",   symbol: "door.left.hand.closed"),
        .init(id: "bedding", title: "Inspect bedding",    symbol: "square.stack.3d.up.fill"),
        .init(id: "observe", title: "Observe the flock",  symbol: "eye.fill")
    ]
}

// MARK: - Feed planner

struct FeedPortion: Identifiable, Codable, Hashable {
    var id = UUID()
    var groupID: UUID? = nil
    var gramsPerBird: Double = 120
    var birds: Int = 0

    /// Total grams per day for this portion.
    var dailyGrams: Double { gramsPerBird * Double(birds) }
    var dailyKg: Double { dailyGrams / 1000.0 }
}

// MARK: - Capacity calculator results

struct CapacityResult: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var zoneID: UUID? = nil
    var areaSqM: Double = 0
    var perchLengthM: Double = 0
    var birds: Int = 0

    /// Recommended floor area per bird (m²) and perch length per bird (m).
    static let areaPerBird = 0.37      // ~4 sq ft
    static let perchPerBird = 0.20     // ~8 in

    var recommendedBirdsByArea: Int { Self.areaPerBird > 0 ? Int(areaSqM / Self.areaPerBird) : 0 }
    var recommendedBirdsByPerch: Int { Self.perchPerBird > 0 ? Int(perchLengthM / Self.perchPerBird) : 0 }
    var maxRecommended: Int { min(recommendedBirdsByArea, recommendedBirdsByPerch) }
    var isOvercrowded: Bool { birds > maxRecommended && maxRecommended > 0 }

    var verdict: String {
        guard maxRecommended > 0 else { return "Enter area and perch length" }
        if isOvercrowded { return "Overcrowded — reduce by \(birds - maxRecommended)" }
        let room = maxRecommended - birds
        return room == 0 ? "At capacity" : "Room for \(room) more"
    }
}

// MARK: - Risk flags (computed, with manual resolution)

enum RiskSeverity: Int, Codable, CaseIterable {
    case info = 0, warning = 1, critical = 2
    var label: String {
        switch self {
        case .info:     return "Info"
        case .warning:  return "Watch"
        case .critical: return "Urgent"
        }
    }
    var hex: String {
        switch self {
        case .info:     return "3E8EA8"
        case .warning:  return "E0A92E"
        case .critical: return "C0504D"
        }
    }
    var color: Color { Color(hex: hex) }
    var symbol: String {
        switch self {
        case .info:     return "info.circle.fill"
        case .warning:  return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        }
    }
}

/// A risk is derived from current data. `key` is a stable string so the user
/// can resolve/dismiss it and have it stay hidden until the condition recurs.
struct RiskFlag: Identifiable, Hashable {
    var key: String
    var title: String
    var detail: String
    var severity: RiskSeverity
    var route: AppRoute

    var id: String { key }
}

// MARK: - Navigation routes

/// Logical destinations the app can route to (used by reminders, risks, dashboard).
enum AppRoute: String, Codable, Hashable {
    case dashboard, water, health, cleaning, route, transport, inventory
    case cost, tasks, reminders, notes, photos, risks, dailyReview
    case weekly, trends, report, quickAdd, groups, zones, capacity
    case checklist, feed, settings
}
