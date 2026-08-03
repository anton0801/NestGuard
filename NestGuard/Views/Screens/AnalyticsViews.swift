//
//  AnalyticsViews.swift
//  NestGuard — Screens 15, 16, 17, 21
//
//  Weekly Trends, Compare Groups, Farm Report, Space & Perch Capacity.
//

import SwiftUI

// MARK: - Screen 15: Weekly Trends

struct WeeklyAnalyticsView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var zoneFilter: UUID? = nil
    @State private var showFilter = false
    @State private var compare = false

    private func careCounts(daysBack: Int) -> [Int] {
        let cal = Calendar.current
        return (0..<daysBack).reversed().map { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { return 0 }
            return store.careLogs.filter {
                cal.isDate($0.date, inSameDayAs: day) && (zoneFilter == nil || $0.zoneID == zoneFilter)
            }.count
        }
    }
    private func weekCareTotal(weeksAgo: Int) -> Int {
        let cal = Calendar.current
        guard let ref = cal.date(byAdding: .weekOfYear, value: -weeksAgo, to: Date()) else { return 0 }
        return store.careLogs.filter {
            cal.isDate($0.date, equalTo: ref, toGranularity: .weekOfYear) && (zoneFilter == nil || $0.zoneID == zoneFilter)
        }.count
    }

    var body: some View {
        ScreenScaffold(title: "Weekly Trends", subtitle: "Care, cost and record momentum",
                       icon: "chart.bar.fill", color: Palette.meadow) {
            HStack(spacing: 12) {
                PrimaryButton(title: compare ? "Daily View" : "Compare Weeks",
                              systemImage: "arrow.left.arrow.right", color: Palette.meadow) {
                    withAnimation { compare.toggle() }; settings.tap()
                }
                PrimaryButton(title: "Filter", systemImage: "line.3.horizontal.decrease.circle",
                              color: Palette.meadowDeep, fill: false) { showFilter = true }
            }

            if zoneFilter != nil {
                HStack {
                    TagChip(text: "Zone: \(store.zoneName(zoneFilter))", color: Palette.meadow, filled: true)
                    Button { zoneFilter = nil } label: {
                        Text("Clear").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    }
                    Spacer()
                }
            }

            HStack(spacing: 14) {
                StatTile(value: "\(Int(store.consistency * 100))%", label: "7-day consistency", systemImage: "checkmark.seal.fill", color: Palette.meadow)
                StatTile(value: "\(careCounts(daysBack: 7).reduce(0, +))", label: "Care entries / wk", systemImage: "square.and.pencil", color: Palette.sky)
            }

            if compare {
                SectionHeader(title: "This week vs last", systemImage: "arrow.left.arrow.right")
                Card {
                    BarChart(values: [Double(weekCareTotal(weeksAgo: 1)), Double(weekCareTotal(weeksAgo: 0))],
                             labels: ["Last week", "This week"], color: Palette.meadow, height: 120)
                }
            } else {
                SectionHeader(title: "Care entries", subtitle: "Last 7 days", systemImage: "calendar")
                Card {
                    LineChart(values: careCounts(daysBack: 7).map(Double.init),
                              labels: weekdayLabels(7), color: Palette.meadow)
                }
            }

            SectionHeader(title: "Weekly spend", subtitle: "Last 6 weeks", systemImage: "dollarsign.circle.fill")
            Card {
                BarChart(values: store.costsByWeek(weeks: 6),
                         labels: (0..<6).reversed().map { $0 == 0 ? "Now" : "−\($0)w" },
                         color: Palette.straw)
            }

            SectionHeader(title: "Supplies", subtitle: "\(store.lowStockItems.count) low of \(store.inventory.count)", systemImage: "archivebox.fill")
            Card {
                HStack(spacing: 14) {
                    ProgressRing(progress: store.inventory.isEmpty ? 0 : Double(store.inventory.count - store.lowStockItems.count) / Double(store.inventory.count),
                                 color: Palette.clay, size: 84, label: "stocked")
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(store.lowStockItems.prefix(3)) { item in
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 12)).foregroundColor(Palette.danger)
                                Text("\(item.name) low").font(.system(size: 13, design: .rounded)).foregroundColor(Palette.label)
                            }
                        }
                        if store.lowStockItems.isEmpty {
                            Text("All supplies above minimum.").font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                        }
                    }
                    Spacer()
                }
            }
        }
        .actionSheet(isPresented: $showFilter) {
            var buttons: [ActionSheet.Button] = [.default(Text("All zones")) { zoneFilter = nil }]
            buttons += store.sortedZones.map { z in .default(Text(z.name)) { zoneFilter = z.id } }
            buttons.append(.cancel())
            return ActionSheet(title: Text("Filter by zone"), buttons: buttons)
        }
    }

    private func weekdayLabels(_ days: Int) -> [String] {
        let cal = Calendar.current
        return (0..<days).reversed().map { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { return "" }
            return Fmt.weekday.string(from: day)
        }
    }
}

// MARK: - Screen 16: Compare Groups

struct TrendCompareView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var selected: Set<UUID> = []
    @State private var showSelect = false
    @State private var applied = false
    @State private var toastMsg: String?

    private var groups: [BirdGroup] { store.groups.filter { selected.contains($0.id) } }

    private func entries(_ g: BirdGroup) -> Int { store.careLogs.filter { $0.groupID == g.id }.count }
    private func cost(_ g: BirdGroup) -> Double { store.costs.filter { $0.groupID == g.id }.reduce(0) { $0 + $1.amount } }

    var body: some View {
        ScreenScaffold(title: "Compare Groups", subtitle: "Side-by-side load across your flock",
                       icon: "chart.bar.doc.horizontal", color: Palette.sky) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Select Groups", systemImage: "checklist", color: Palette.sky) { showSelect = true }
                PrimaryButton(title: "Apply", systemImage: "checkmark", color: Palette.meadowDeep, fill: false) {
                    guard !groups.isEmpty else {
                        settings.tap()
                        toastMsg = store.groups.isEmpty ? "Create a bird group first" : "Select a group first"
                        return
                    }
                    withAnimation { applied = true }; settings.success()
                    toastMsg = "\(groups.count) group\(groups.count == 1 ? "" : "s") compared"
                }
            }

            if groups.isEmpty {
                Card { EmptyState(systemImage: "chart.bar.doc.horizontal", title: "Pick groups",
                                  message: "Select two or more groups, then Apply to compare.") }
            } else {
                SectionHeader(title: "Care entries", systemImage: "square.and.pencil")
                Card {
                    BarChart(values: groups.map { Double(entries($0)) },
                             labels: groups.map { $0.name }, color: Palette.sky)
                }
                SectionHeader(title: "Spend per group", systemImage: "dollarsign.circle.fill")
                Card {
                    BarChart(values: groups.map { cost($0) },
                             labels: groups.map { $0.name }, color: Palette.straw)
                }
                SectionHeader(title: "Breakdown", systemImage: "tablecells")
                VStack(spacing: 10) {
                    ForEach(groups) { g in
                        HStack(spacing: 12) {
                            Circle().fill(g.color).frame(width: 12, height: 12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.name).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                                Text("\(g.count) birds · \(store.zoneName(g.zoneID))")
                                    .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(entries(g)) entries").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.sky)
                                Text(settings.money(cost(g))).font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                            }
                        }
                        .cardSurface(13)
                    }
                }
            }
        }
        .toast($toastMsg)
        .onAppear { if selected.isEmpty { selected = Set(store.groups.prefix(3).map { $0.id }) } }
        .sheet(isPresented: $showSelect) { selectSheet }
    }

    private var selectSheet: some View {
        FormSheet(title: "Select Groups", saveTitle: "Done",
                  onCancel: { showSelect = false }, onSave: { showSelect = false }) {
            if store.groups.isEmpty {
                EmptyState(systemImage: "bird", title: "No groups yet",
                           message: "Create bird groups in Bird Groups — they show up here to compare.")
            }
            ForEach(store.groups) { g in
                Button {
                    if selected.contains(g.id) { selected.remove(g.id) } else { selected.insert(g.id) }
                    settings.tap()
                } label: {
                    HStack(spacing: 12) {
                        Circle().fill(g.color).frame(width: 14, height: 14)
                        Text(g.name).font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                        Spacer()
                        Image(systemName: selected.contains(g.id) ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22)).foregroundColor(selected.contains(g.id) ? Palette.meadow : Palette.tertiary)
                    }
                    .cardSurface(14)
                }.buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - Screen 17: Farm Report

struct ReportBuilderView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings

    enum Period: String, CaseIterable, Identifiable { case week, month, all
        var id: String { rawValue }
        var label: String { self == .week ? "Last 7 days" : (self == .month ? "This month" : "All time") }
    }
    @State private var period: Period = .week
    @State private var generated = false
    @State private var shareURL: IDWrapURL? = nil
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "Farm Report", subtitle: "Bundle events, costs, tasks & alerts",
                       icon: "doc.text.fill", color: Palette.meadowDeep) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Generate Report", systemImage: "doc.badge.gearshape", color: Palette.meadowDeep) {
                    withAnimation { generated = true }; settings.success(); toastMsg = "Report generated"
                }
                PrimaryButton(title: "Export PDF", systemImage: "square.and.arrow.up", color: Palette.meadow, fill: false) {
                    exportPDF()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Period").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                SegmentedChips(items: Period.allCases, label: { $0.label }, selection: $period, color: Palette.meadowDeep)
            }

            if generated {
                ForEach(Array(sections().enumerated()), id: \.offset) { _, section in
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(section.0).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(Palette.meadowDeep)
                            ForEach(Array(section.1.enumerated()), id: \.offset) { _, line in
                                HStack(alignment: .top, spacing: 8) {
                                    Circle().fill(Palette.meadow).frame(width: 5, height: 5).padding(.top, 6)
                                    Text(line).font(.system(size: 14, design: .rounded)).foregroundColor(Palette.label)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                }
            } else {
                Card { EmptyState(systemImage: "doc.text.magnifyingglass", title: "No report yet",
                                  message: "Pick a period and tap Generate Report to preview, then Export PDF.") }
            }
        }
        .toast($toastMsg)
        .sheet(item: $shareURL) { wrap in ShareSheet(items: [wrap.url]) }
    }

    private func dateInRange(_ date: Date) -> Bool {
        let cal = Calendar.current
        switch period {
        case .week:  return date >= cal.date(byAdding: .day, value: -7, to: Date())!
        case .month: return cal.isDate(date, equalTo: Date(), toGranularity: .month)
        case .all:   return true
        }
    }

    private func sections() -> [(String, [String])] {
        let care = store.careLogs.filter { dateInRange($0.date) }
        let costEntries = store.costs.filter { dateInRange($0.date) }
        let totalCost = costEntries.reduce(0) { $0 + $1.amount }

        var summary = [
            "Period: \(period.label)",
            "Birds tracked: \(store.totalBirds) across \(store.groups.count) groups",
            "Zones: \(store.zones.count)",
            "7-day care consistency: \(Int(store.consistency * 100))%"
        ]
        summary.append("Care entries logged: \(care.count)")
        summary.append("Total spend: \(settings.money(totalCost))")

        let careByKind = CareKind.allCases.compactMap { kind -> String? in
            let c = care.filter { $0.kind == kind }.count
            return c > 0 ? "\(kind.label): \(c)" : nil
        }
        let costByCat = CostCategory.allCases.compactMap { cat -> String? in
            let amt = costEntries.filter { $0.category == cat }.reduce(0) { $0 + $1.amount }
            return amt > 0 ? "\(cat.label): \(settings.money(amt))" : nil
        }
        let openTasks = store.openTasks.map { "\($0.title) (\($0.priority.label))" }
        let alerts = store.activeRisks.map { "[\($0.severity.label)] \($0.title) — \($0.detail)" }

        return [
            ("Summary", summary),
            ("Care activity", careByKind.isEmpty ? ["No care entries in this period."] : careByKind),
            ("Costs", costByCat.isEmpty ? ["No costs in this period."] : costByCat),
            ("Open tasks", openTasks.isEmpty ? ["No open tasks."] : openTasks),
            ("Alerts", alerts.isEmpty ? ["No active alerts."] : alerts)
        ]
    }

    private func exportPDF() {
        if !generated { generated = true }
        if let url = ReportPDF.make(title: "NestGuard Farm Report", sections: sections()) {
            shareURL = IDWrapURL(url: url); settings.success()
        } else {
            toastMsg = "Could not create PDF"
        }
    }
}

struct IDWrapURL: Identifiable { let id = UUID(); let url: URL }

// MARK: - Screen 21: Space & Perch Capacity

struct CapacityCalculatorView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var zoneID: UUID? = nil
    @State private var areaDisplay: Double = 9
    @State private var perchDisplay: Double = 4
    @State private var birds: Double = 20
    @State private var result: CapacityResult? = nil
    @State private var toastMsg: String?

    // Area conversion: stored m², displayed m² or ft².
    private var areaUnit: String { settings.units == .metric ? "m²" : "ft²" }
    private func areaToMetric(_ v: Double) -> Double { settings.units == .metric ? v : v / 10.7639 }
    private func lengthToMetric(_ v: Double) -> Double { settings.units == .metric ? v : v / 3.28084 }

    private func compute() -> CapacityResult {
        CapacityResult(zoneID: zoneID,
                       areaSqM: areaToMetric(areaDisplay),
                       perchLengthM: lengthToMetric(perchDisplay),
                       birds: Int(birds))
    }

    var body: some View {
        ScreenScaffold(title: "Space & Perch Capacity", subtitle: "Spot overcrowding before it's a problem",
                       icon: "ruler.fill", color: Palette.clay) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Calculate", systemImage: "function", color: Palette.clay) {
                    withAnimation { result = compute() }; settings.tap()
                }
                PrimaryButton(title: "Save Result", systemImage: "tray.and.arrow.down.fill",
                              color: Palette.meadowDeep, fill: false) { saveResult() }
            }

            Card {
                VStack(alignment: .leading, spacing: 16) {
                    ZonePickerField(zones: store.sortedZones, selection: $zoneID)
                    NGNumberField(title: "Floor area", value: $areaDisplay, systemImage: "square.dashed", suffix: areaUnit)
                    NGNumberField(title: "Perch length", value: $perchDisplay, systemImage: "ruler", suffix: settings.lengthUnit)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Birds: \(Int(birds))").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                        Slider(value: $birds, in: 1...200, step: 1).accentColor(Palette.clay)
                    }
                }
            }

            if let r = result {
                let over = r.isOvercrowded
                Card {
                    VStack(spacing: 14) {
                        ZStack {
                            Circle().fill((over ? Palette.danger : Palette.meadow).opacity(0.14)).frame(width: 96, height: 96)
                            Image(systemName: over ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                                .font(.system(size: 40, weight: .bold)).foregroundColor(over ? Palette.danger : Palette.meadow)
                        }
                        Text(r.verdict).font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundColor(over ? Palette.danger : Palette.meadowDeep).multilineTextAlignment(.center)
                        HStack(spacing: 14) {
                            capMetric("\(r.recommendedBirdsByArea)", "by floor area")
                            capMetric("\(r.recommendedBirdsByPerch)", "by perch")
                            capMetric("\(r.maxRecommended)", "recommended max")
                        }
                        Text("Guideline: \(Fmt.num(CapacityResult.areaPerBird)) m²/bird floor · \(Fmt.num(CapacityResult.perchPerBird)) m/bird perch.")
                            .font(.system(size: 11, design: .rounded)).foregroundColor(Palette.tertiary).multilineTextAlignment(.center)
                    }
                }
            } else {
                Card { EmptyState(systemImage: "ruler", title: "Enter your numbers",
                                  message: "Set area, perch and bird count, then Calculate.") }
            }

            if !store.capacityResults.isEmpty {
                SectionHeader(title: "Saved results", systemImage: "clock.arrow.circlepath")
                VStack(spacing: 10) {
                    ForEach(store.capacityResults.sorted { $0.date > $1.date }.prefix(5)) { r in
                        HStack(spacing: 12) {
                            IconBadge(systemImage: r.isOvercrowded ? "exclamationmark.triangle.fill" : "checkmark.circle.fill",
                                      color: r.isOvercrowded ? Palette.danger : Palette.meadow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.zoneName(r.zoneID)).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                                Text("\(r.birds) birds · \(r.verdict)").font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            Text(Fmt.shortDate.string(from: r.date)).font(.system(size: 11, design: .rounded)).foregroundColor(Palette.tertiary)
                        }
                        .cardSurface(12)
                        .contextMenu {
                            Button {
                                store.capacityResults.removeAll { $0.id == r.id }
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
        }
        .toast($toastMsg)
        .onAppear { if zoneID == nil { zoneID = store.sortedZones.first?.id } }
    }

    private func capMetric(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundColor(Palette.label)
            Text(label).font(.system(size: 11, weight: .medium, design: .rounded)).foregroundColor(Palette.secondary)
                .multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity)
    }
    private func saveResult() {
        let r = result ?? compute()
        store.capacityResults.insert(r, at: 0)
        result = r
        let text = r.isOvercrowded ? "Saved — overcrowding flagged" : "Result saved"
        if let msg = store.confirmSave(text) { settings.success(); toastMsg = msg }
    }
}
