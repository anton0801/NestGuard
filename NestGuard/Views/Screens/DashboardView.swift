//
//  DashboardView.swift
//  NestGuard — Screen 1: Today Overview
//
//  The hub. Shows flock status, today's actions, quick alerts and a grid that
//  reaches every other screen. Buttons: Add Record / Open Analytics.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var toastMsg: String?

    private let grid = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {

                // Header
                VStack(alignment: .leading, spacing: 3) {
                    Text(Fmt.greeting()).font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.secondary)
                    Text("Today Overview").font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.label)
                    Text(Fmt.dayMonth.string(from: Date()))
                        .font(.system(size: 14, design: .rounded)).foregroundColor(Palette.tertiary)
                }
                .padding(.top, 6)

                // Primary actions
                HStack(spacing: 12) {
                    NavButton("Add Record", systemImage: "plus", color: settings.accentColor) {
                        QuickAddView()
                    }
                    NavButton("Open Analytics", systemImage: "chart.bar.fill",
                              color: Palette.meadowDeep, fill: false) {
                        WeeklyAnalyticsView()
                    }
                }

                // First run / emptied farm — the only route to the demo data
                if store.isEmpty { startHereCard }

                // Snapshot
                snapshot

                // Needs attention
                if !store.activeRisks.isEmpty {
                    SectionHeader(title: "Needs attention",
                                  subtitle: "\(store.activeRisks.count) open alert\(store.activeRisks.count == 1 ? "" : "s")",
                                  systemImage: "exclamationmark.triangle.fill")
                    VStack(spacing: 10) {
                        ForEach(store.activeRisks.prefix(3)) { risk in
                            NavigationLink(destination: FeatureCatalog.destination(risk.route)) {
                                riskRow(risk)
                            }.buttonStyle(PressableStyle())
                        }
                        if store.activeRisks.count > 3 {
                            NavButton("Review all alerts", systemImage: "arrow.right",
                                      color: Palette.danger, fill: false) { RiskFlagsView() }
                        }
                    }
                }

                // Today's actions
                SectionHeader(title: "Today", subtitle: "What's on the plan", systemImage: "sun.max.fill")
                todaySection

                // Flock
                SectionHeader(title: "Your flock", subtitle: "\(store.totalBirds) birds · \(store.groups.count) groups",
                              systemImage: "bird.fill")
                flockSection

                // All tools
                SectionHeader(title: "All tools", subtitle: "Every NestGuard screen", systemImage: "square.grid.2x2.fill")
                LazyVGrid(columns: grid, spacing: 12) {
                    ForEach(FeatureCatalog.all) { f in
                        NavigationLink(destination: FeatureCatalog.destination(f.route)) {
                            featureTile(f)
                        }.buttonStyle(PressableStyle())
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 110)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .toast($toastMsg)
    }

    // MARK: First run

    /// Shown while nothing has been recorded. Sample data is loaded from here
    /// on request only — never automatically.
    private var startHereCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    IconBadge(systemImage: "sparkles", color: settings.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.isFirstLaunch ? "Welcome to NestGuard" : "Your farm is empty")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.label)
                        Text("Start with your own zones, or explore a demo farm first.")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundColor(Palette.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                NavButton("Add Your First Zone", systemImage: "map.fill", color: settings.accentColor) {
                    CoopZonesView()
                }
                PrimaryButton(title: "Load Sample Farm", systemImage: "square.stack.3d.up.fill",
                              color: Palette.meadowDeep, fill: false) { loadSample() }
                Text("The sample farm is demo content — you can erase it any time in App Preferences.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(Palette.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func loadSample() {
        let result = store.loadSampleData()
        guard result != .notSaved else { return }   // the banner explains
        NotificationManager.shared.reschedule(all: store.reminders, enabled: settings.notificationsEnabled)
        if case .filesLeftBehind(let count) = result {
            toastMsg = "Loaded — \(count) old photo file\(count == 1 ? "" : "s") would not delete"
        } else {
            settings.success(); toastMsg = "Sample farm loaded"
        }
    }

    // MARK: Snapshot card

    private var snapshot: some View {
        HStack(spacing: 16) {
            ProgressRing(progress: store.consistency, color: settings.accentColor, size: 96, label: "7-day care")
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    miniStat("\(store.totalBirds)", "Birds", "bird.fill", Palette.straw)
                    miniStat("\(store.zones.count)", "Zones", "map.fill", Palette.meadow)
                }
                HStack(spacing: 10) {
                    miniStat("\(store.openTasks.count)", "Open tasks", "checkmark.square.fill", Palette.sky)
                    miniStat("\(store.activeRisks.count)", "Alerts", "exclamationmark.triangle.fill", Palette.danger)
                }
            }
        }
        .cardSurface(16)
    }

    private func miniStat(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundColor(color)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                Text(label).font(.system(size: 11, design: .rounded)).foregroundColor(Palette.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Palette.surfaceAlt)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func riskRow(_ risk: RiskFlag) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: risk.severity.symbol, color: risk.severity.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(risk.title).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label).lineLimit(1)
                Text(risk.detail).font(.system(size: 13, design: .rounded))
                    .foregroundColor(Palette.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            TagChip(text: risk.severity.label, color: risk.severity.color)
        }
        .cardSurface(13)
    }

    // MARK: Today section

    @ViewBuilder private var todaySection: some View {
        let cal = Calendar.current
        let dueCleaning = store.cleaningTasks.filter {
            !$0.done && cal.isDateInToday($0.dueDate) || $0.isOverdue
        }
        let dueTasks = store.openTasks.filter { t in
            if let d = t.dueDate { return cal.isDateInToday(d) || d < Date() }
            return t.priority == .high
        }
        let activeReminders = store.reminders.filter { $0.enabled }

        if dueCleaning.isEmpty && dueTasks.isEmpty && activeReminders.isEmpty {
            Card { EmptyState(systemImage: "checkmark.seal.fill", title: "All clear",
                              message: "Nothing scheduled right now. Add a record to get started.") }
        } else {
            VStack(spacing: 10) {
                ForEach(dueCleaning.prefix(2)) { task in
                    actionRow(icon: task.kind.symbol, color: Palette.meadow, title: task.title,
                              subtitle: "\(store.zoneName(task.zoneID)) · \(task.isOverdue ? "overdue" : "due today")",
                              tag: "Clean")
                }
                ForEach(dueTasks.prefix(2)) { task in
                    actionRow(icon: "checkmark.square.fill", color: task.priority.color, title: task.title,
                              subtitle: task.dueDate.map { Fmt.relativeDay($0) } ?? task.priority.label,
                              tag: task.priority.label)
                }
                ForEach(activeReminders.prefix(2)) { r in
                    actionRow(icon: r.kind.symbol, color: Palette.straw, title: r.title.isEmpty ? r.kind.label : r.title,
                              subtitle: "Reminder at \(r.timeString)", tag: "Prompt")
                }
            }
        }
    }

    private func actionRow(icon: String, color: Color, title: String, subtitle: String, tag: String) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: icon, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label).lineLimit(1)
                Text(subtitle).font(.system(size: 13, design: .rounded))
                    .foregroundColor(Palette.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            TagChip(text: tag, color: color)
        }
        .cardSurface(13)
    }

    // MARK: Flock

    private var flockSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(store.groups) { g in
                    NavigationLink(destination: GroupBuilderView()) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Circle().fill(g.color).frame(width: 12, height: 12)
                                Image(systemName: g.type.symbol).foregroundColor(Palette.secondary)
                                Spacer()
                            }
                            Text("\(g.count)").font(.system(size: 26, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.label)
                            Text(g.name).font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(Palette.label).lineLimit(1)
                            Text(store.zoneName(g.zoneID)).font(.system(size: 12, design: .rounded))
                                .foregroundColor(Palette.secondary).lineLimit(1)
                        }
                        .frame(width: 130, alignment: .leading)
                        .cardSurface(14)
                    }.buttonStyle(PressableStyle())
                }
                NavigationLink(destination: GroupBuilderView()) {
                    VStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill").font(.system(size: 26)).foregroundColor(settings.accentColor)
                        Text("Add group").font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(settings.accentColor)
                    }
                    .frame(width: 110, height: 120)
                    .background(settings.accentColor.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
                }.buttonStyle(PressableStyle())
            }
        }
    }

    private func featureTile(_ f: Feature) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            IconBadge(systemImage: f.icon, color: f.color, size: 40)
            Text(f.title).font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(Palette.label).lineLimit(1)
            Text(f.subtitle).font(.system(size: 12, design: .rounded))
                .foregroundColor(Palette.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(14)
    }
}
