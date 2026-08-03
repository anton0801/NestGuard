//
//  SampleData.swift
//  NestGuard
//
//  Builds a realistic demo farm so every screen can be explored with content.
//  Never runs on launch — only `DataStore.loadSampleData()` calls it, which is
//  wired to an explicit button. All dates are relative to today.
//

import Foundation

extension DataStore {

    func seedSampleData() {
        let cal = Calendar.current
        let today = Date()
        func day(_ offset: Int, hour: Int = 8) -> Date {
            let base = cal.date(byAdding: .day, value: offset, to: today) ?? today
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
        }

        // Zones ---------------------------------------------------------------
        let mainCoop = Zone(name: "Main Coop", kind: .coop, order: 0, note: "Layer flock", colorHex: "4C8C5A")
        let yard     = Zone(name: "Yard", kind: .yard, order: 1, note: "Free-range run", colorHex: "7FB069")
        let aviary   = Zone(name: "Aviary", kind: .aviary, order: 2, note: "Bantams & quail", colorHex: "3E8EA8")
        let transit  = Zone(name: "Transit Area", kind: .transit, order: 3, note: "Loading bay", colorHex: "C97B4A")
        zones = [mainCoop, yard, aviary, transit]

        // Groups --------------------------------------------------------------
        let layers  = BirdGroup(name: "Brown Layers", type: .hen, count: 18, zoneID: mainCoop.id, colorHex: "C97B4A", note: "Daily eggs")
        let roosters = BirdGroup(name: "Roosters", type: .rooster, count: 2, zoneID: yard.id, colorHex: "C0504D")
        let bantams = BirdGroup(name: "Bantams", type: .hen, count: 9, zoneID: aviary.id, colorHex: "9B4D6E")
        let chicks  = BirdGroup(name: "Spring Chicks", type: .chick, count: 12, zoneID: mainCoop.id, colorHex: "E0A92E", note: "6 weeks old")
        groups = [layers, roosters, bantams, chicks]

        // Care logs -----------------------------------------------------------
        careLogs = [
            CareLog(date: day(0, hour: 7), kind: .feeding, zoneID: mainCoop.id, groupID: layers.id, detail: "Morning layer feed", quantity: 2.4),
            CareLog(date: day(0, hour: 7), kind: .water, zoneID: mainCoop.id, detail: "Refilled drinkers"),
            CareLog(date: day(-1, hour: 18), kind: .cleaning, zoneID: aviary.id, detail: "Swept aviary floor"),
            CareLog(date: day(-1, hour: 8), kind: .observation, zoneID: yard.id, groupID: roosters.id, detail: "Active, normal"),
            CareLog(date: day(-2, hour: 7), kind: .feeding, zoneID: aviary.id, groupID: bantams.id, detail: "Bantam mix", quantity: 0.8),
            CareLog(date: day(-3, hour: 17), kind: .move, zoneID: transit.id, detail: "Moved 3 birds to aviary")
        ]

        // Water logs ----------------------------------------------------------
        waterLogs = [
            WaterLog(date: day(0, hour: 7), zoneID: mainCoop.id, waterOK: true, temperatureC: 19, ventilation: .good, drinkerCondition: "Clean", note: "All good"),
            WaterLog(date: day(-1, hour: 14), zoneID: aviary.id, waterOK: true, temperatureC: 27, ventilation: .fair, drinkerCondition: "Slight algae", note: "Warm afternoon", isAlert: true)
        ]

        // Observations --------------------------------------------------------
        observations = [
            HealthObservation(date: day(-1, hour: 8), groupID: bantams.id, zoneID: aviary.id, activity: .normal, appetite: .normal, appearance: "Bright", symptom: ""),
            HealthObservation(date: day(0, hour: 8), groupID: chicks.id, zoneID: mainCoop.id, activity: .low, appetite: .low, appearance: "One chick quiet", symptom: "Lethargic chick", flagged: true)
        ]

        // Cleaning tasks ------------------------------------------------------
        cleaningTasks = [
            CleaningTask(title: "Replace coop litter", kind: .litter, zoneID: mainCoop.id, dueDate: day(-1), recurrenceDays: 7),
            CleaningTask(title: "Sanitize drinkers", kind: .drinkers, zoneID: aviary.id, dueDate: day(1), recurrenceDays: 3),
            CleaningTask(title: "Deep clean nest boxes", kind: .deepClean, zoneID: mainCoop.id, dueDate: day(4), recurrenceDays: 14)
        ]

        // Route ---------------------------------------------------------------
        routes = [
            CareRoute(name: "Morning Round", zoneOrder: [mainCoop.id, aviary.id, yard.id, transit.id], minutesPerStop: 6, note: "Feed, water, eggs")
        ]

        // Transport -----------------------------------------------------------
        transportPlans = [
            TransportPlan(title: "Market run", departure: day(2, hour: 6), stops: "Farm → Market → Home",
                          crates: [
                            Crate(label: "Crate A", birdCount: 4, hasWater: true, loaded: false),
                            Crate(label: "Crate B", birdCount: 4, hasWater: false, loaded: false)
                          ], note: "Bring extra water bottle")
        ]

        // Inventory -----------------------------------------------------------
        inventory = [
            InventoryItem(name: "Layer Feed", category: .feed, quantity: 24, unit: .kg, minLevel: 10),
            InventoryItem(name: "Chick Starter", category: .feed, quantity: 6, unit: .kg, minLevel: 8),
            InventoryItem(name: "Pine Shavings", category: .bedding, quantity: 4, unit: .bags, minLevel: 2),
            InventoryItem(name: "Oyster Shell", category: .supplement, quantity: 3, unit: .kg, minLevel: 1),
            InventoryItem(name: "Drinker Cups", category: .drinker, quantity: 12, unit: .units, minLevel: 4)
        ]

        // Costs ---------------------------------------------------------------
        costs = [
            CostEntry(date: day(-2), category: .feed, amount: 42, groupID: layers.id, note: "Feed sack"),
            CostEntry(date: day(-9), category: .bedding, amount: 18, note: "Shavings x2"),
            CostEntry(date: day(-12), category: .equipment, amount: 65, note: "New drinker"),
            CostEntry(date: day(-16), category: .vet, amount: 30, groupID: chicks.id, note: "Checkup"),
            CostEntry(date: day(-1), category: .supplies, amount: 12, note: "Grit")
        ]

        // Tasks ---------------------------------------------------------------
        tasks = [
            FarmTask(title: "Fix run netting", priority: .high, dueDate: day(1), zoneID: yard.id),
            FarmTask(title: "Order layer feed", priority: .normal, dueDate: day(3)),
            FarmTask(title: "Trim perch splinters", priority: .low, dueDate: day(6), zoneID: mainCoop.id),
            FarmTask(title: "Photograph nest boxes", priority: .normal, done: true)
        ]

        // Reminders -----------------------------------------------------------
        reminders = [
            Reminder(title: "Morning round", kind: .morning, hour: 7, minute: 0, enabled: true),
            Reminder(title: "Evening lockup", kind: .evening, hour: 19, minute: 0, enabled: true),
            Reminder(title: "Market departure", kind: .transport, hour: 6, minute: 0, enabled: false)
        ]

        // Notes ---------------------------------------------------------------
        notes = [
            FarmNote(date: day(-1), title: "Nest box hens", body: "Two hens favouring left nest box; rotate bedding.", zoneID: mainCoop.id, groupID: layers.id, tag: "behaviour"),
            FarmNote(date: day(-4), title: "Aviary draft", body: "Cold draft on north wall after rain.", zoneID: aviary.id, tag: "repair")
        ]

        // Feed portions -------------------------------------------------------
        feedPortions = [
            FeedPortion(groupID: layers.id, gramsPerBird: 130, birds: layers.count),
            FeedPortion(groupID: bantams.id, gramsPerBird: 90, birds: bantams.count)
        ]

        // Capacity ------------------------------------------------------------
        capacityResults = [
            CapacityResult(date: day(-5), zoneID: mainCoop.id, areaSqM: 9, perchLengthM: 4, birds: 30)
        ]

        // A couple of checklist items already done today to make the ring lively.
        toggleCheck(today, .morning, ChecklistItemDef.all[0])
        toggleCheck(today, .morning, ChecklistItemDef.all[1])
    }
}
