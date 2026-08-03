//
//  ReviewViews.swift
//  NestGuard — Screens 13 & 14
//
//  Farm Alerts (risk review/resolve) and End of Day Review.
//

import SwiftUI

// MARK: - Screen 13: Farm Alerts

struct RiskFlagsView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var toastMsg: String?

    private var risks: [RiskFlag] { store.activeRisks }

    var body: some View {
        ScreenScaffold(title: "Farm Alerts", subtitle: "Risks gathered from across the app",
                       icon: "exclamationmark.triangle.fill", color: Palette.danger) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Review Flags", systemImage: "arrow.clockwise", color: Palette.danger) {
                    settings.tap()
                    toastMsg = risks.isEmpty ? "No open flags 🎉" : "\(risks.count) flag\(risks.count == 1 ? "" : "s") to review"
                }
                PrimaryButton(title: "Resolve Top", systemImage: "checkmark.circle.fill",
                              color: Palette.meadowDeep, fill: false) { resolveTop() }
            }

            // Severity summary
            HStack(spacing: 10) {
                ForEach(RiskSeverity.allCases, id: \.self) { sev in
                    let count = risks.filter { $0.severity == sev }.count
                    VStack(spacing: 6) {
                        Image(systemName: sev.symbol).font(.system(size: 18, weight: .bold)).foregroundColor(sev.color)
                        Text("\(count)").font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundColor(Palette.label)
                        Text(sev.label).font(.system(size: 11, weight: .medium, design: .rounded)).foregroundColor(Palette.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(sev.color.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }

            if risks.isEmpty {
                Card { EmptyState(systemImage: "checkmark.shield.fill", title: "All clear",
                                  message: "No active risks. NestGuard watches overdue cleaning, low stock, flags and crowding.") }
            } else {
                SectionHeader(title: "Open flags", subtitle: "Most urgent first", systemImage: "list.bullet")
                VStack(spacing: 10) { ForEach(risks) { riskRow($0) } }
            }

            if !store.resolvedRisks.isEmpty {
                Button {
                    withAnimation { store.resolvedRisks.removeAll() }; settings.tap()
                    toastMsg = store.confirmSave("Dismissed flags restored")
                } label: {
                    Label("Restore \(store.resolvedRisks.count) dismissed", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                }.padding(.top, 4)
            }
        }
        .toast($toastMsg)
    }

    private func riskRow(_ risk: RiskFlag) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(systemImage: risk.severity.symbol, color: risk.severity.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(risk.title).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                    Text(risk.detail).font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
                }
                Spacer(minLength: 4)
                TagChip(text: risk.severity.label, color: risk.severity.color)
            }
            HStack(spacing: 10) {
                NavigationLink(destination: FeatureCatalog.destination(risk.route)) {
                    HStack(spacing: 5) { Image(systemName: "arrow.right.circle.fill"); Text("Open") }
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .foregroundColor(Palette.sky).background(Palette.sky.opacity(0.14)).clipShape(Capsule())
                }.buttonStyle(PressableStyle())
                ChipButton(title: "Resolve", systemImage: "checkmark", color: Palette.meadow) {
                    withAnimation { store.resolveRisk(risk) }
                    if let msg = store.confirmSave("Resolved") { settings.success(); toastMsg = msg }
                }
            }
        }
        .cardSurface(14)
    }

    private func resolveTop() {
        guard let top = risks.first else { toastMsg = "Nothing to resolve"; settings.tap(); return }
        withAnimation { store.resolveRisk(top) }
        if let msg = store.confirmSave("Resolved: \(top.title)") { settings.success(); toastMsg = msg }
    }
}

// MARK: - Screen 14: End of Day Review

struct DailyReviewView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var toastMsg: String?
    @State private var celebrate = false

    private let today = Date()
    private var dayDone: Bool { store.completedDays.contains(store.dayKey(today)) }

    private var missingChecklist: [(CheckPeriod, ChecklistItemDef)] {
        var out: [(CheckPeriod, ChecklistItemDef)] = []
        for period in CheckPeriod.allCases where !store.isSkipped(today, period) {
            for item in ChecklistItemDef.all where !store.isChecked(today, period, item) {
                out.append((period, item))
            }
        }
        return out
    }
    private var dueTasksToday: [FarmTask] {
        store.openTasks.filter { t in
            if let d = t.dueDate { return Calendar.current.isDateInToday(d) || d < Date() }
            return false
        }
    }
    private var careToday: Int {
        store.careLogs.filter { Calendar.current.isDateInToday($0.date) }.count
    }

    var body: some View {
        ScreenScaffold(title: "End of Day Review", subtitle: "Close the loop before you save the day",
                       icon: "moon.stars.fill", color: Palette.berry) {
            HStack(spacing: 12) {
                PrimaryButton(title: dayDone ? "Day Saved" : "Complete Day",
                              systemImage: dayDone ? "checkmark.seal.fill" : "checkmark", color: Palette.berry) {
                    completeDay()
                }
                NavButton("Add Missing", systemImage: "plus", color: Palette.meadowDeep, fill: false) {
                    QuickAddView()
                }
            }

            // Snapshot
            HStack(spacing: 16) {
                ProgressRing(progress: store.consistency, color: Palette.berry, size: 92, label: "7-day")
                VStack(alignment: .leading, spacing: 10) {
                    reviewStat("\(careToday)", "Entries today", "square.and.pencil")
                    reviewStat("\(store.openTasks.count)", "Open tasks", "checkmark.square")
                    reviewStat("\(streak()) day", "Review streak", "flame.fill")
                }
                Spacer(minLength: 0)
            }
            .cardSurface(16)

            // Closed vs missing
            SectionHeader(title: "Still open", subtitle: "What to tidy before bed", systemImage: "checklist.unchecked")
            if missingChecklist.isEmpty && dueTasksToday.isEmpty && store.overdueCleaning.isEmpty {
                Card {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(Palette.meadow)
                        Text("Everything's closed for today. Nicely done!")
                            .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                    }
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(missingChecklist.prefix(6), id: \.1.id) { period, item in
                        openRow(icon: item.symbol, color: Palette.leaf, title: item.title, tag: period.label)
                    }
                    ForEach(dueTasksToday.prefix(4)) { task in
                        openRow(icon: "checkmark.square.fill", color: task.priority.color, title: task.title, tag: "Task")
                    }
                    ForEach(store.overdueCleaning.prefix(3)) { c in
                        openRow(icon: c.kind.symbol, color: Palette.danger, title: c.title, tag: "Overdue")
                    }
                }
            }

            if dayDone {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill").foregroundColor(Palette.meadow)
                    Text("Day saved — see you tomorrow.").font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.meadowDeep)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.meadow.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .toast($toastMsg)
        .overlay(celebrate ? ReviewConfetti() : nil)
    }

    private func reviewStat(_ value: String, _ label: String, _ icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.berry)
            Text(value).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
            Text(label).font(.system(size: 12, design: .rounded)).foregroundColor(Palette.secondary)
        }
    }
    private func openRow(icon: String, color: Color, title: String, tag: String) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: icon, color: color, size: 38)
            Text(title).font(.system(size: 15, weight: .medium, design: .rounded)).foregroundColor(Palette.label).lineLimit(1)
            Spacer(minLength: 4)
            TagChip(text: tag, color: color)
        }
        .cardSurface(12)
    }

    private func completeDay() {
        store.completedDays.insert(store.dayKey(today))
        guard let msg = store.confirmSave("Day completed — \(streak()) day streak") else { return }
        settings.success()
        toastMsg = msg
        withAnimation { celebrate = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation { celebrate = false } }
    }
    private func streak() -> Int {
        let cal = Calendar.current
        var count = 0
        var day = today
        while store.completedDays.contains(store.dayKey(day)) {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }
}

/// Lightweight confetti burst shown when a day is completed.
struct ReviewConfetti: View {
    @State private var go = false
    private let pieces = 22
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<pieces, id: \.self) { i in
//                    let colors: [Color] = [Palette.meadow, Palette.straw, Palette.berry, Palette.sky, Palette.clay]
//                    RoundedRectangle(cornerRadius: 2)
//                        .fill(colors[i % colors.count])
//                        .frame(width: 8, height: 12)
//                        .rotationEffect(.degrees(Double(i) * 33))
//                        .position(x: geo.size.width * (0.1 + 0.8 * (Double(i % 7) / 6)),
//                                  y: go ? geo.size.height + 40 : -40)
//                        .opacity(go ? 0 : 1)
//                        .animation(.easeIn(duration: 1.4).delay(Double(i) * 0.02), value: go)
                    let colors: [Color] = [Palette.meadow, Palette.straw, Palette.berry, Palette.sky, Palette.clay]
                    let rotation: Angle = .degrees(Double(i) * 33)
                    let xFraction: CGFloat = 0.1 + 0.8 * (CGFloat(i % 7) / 6)
                    let posX: CGFloat = geo.size.width * xFraction
                    let posY: CGFloat = go ? geo.size.height + 40 : -40
                    let delay: Double = Double(i) * 0.02

                    RoundedRectangle(cornerRadius: 2)
                        .fill(colors[i % colors.count])
                        .frame(width: 8, height: 12)
                        .rotationEffect(rotation)
                        .position(x: posX, y: posY)
                        .opacity(go ? 0 : 1)
                        .animation(.easeIn(duration: 1.4).delay(delay), value: go)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { go = true }
        .onDisappear { go = false }
    }
}
