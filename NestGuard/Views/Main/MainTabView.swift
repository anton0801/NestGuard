//
//  MainTabView.swift
//  NestGuard
//
//  Custom bottom tab bar + the five section hubs. All five tab roots are kept
//  alive in a ZStack so navigation state is preserved when switching. Every one
//  of the 24 functional screens is reachable from here or from the Dashboard
//  feature grid via the shared FeatureCatalog.
//

import SwiftUI

// MARK: - Tabs

enum Tab: Int, CaseIterable, Identifiable {
    case dashboard, care, routes, inventory, insights
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .dashboard: return "Home"
        case .care:      return "Care"
        case .routes:    return "Routes"
        case .inventory: return "Stock"
        case .insights:  return "Insights"
        }
    }
    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .care:      return "heart.text.square.fill"
        case .routes:    return "map.fill"
        case .inventory: return "shippingbox.fill"
        case .insights:  return "chart.bar.xaxis"
        }
    }
}

struct MainTabView: View {
    @State private var selection: Tab = .dashboard
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        ZStack(alignment: .bottom) {
            Palette.background.ignoresSafeArea()

            ZStack {
                ForEach(Tab.allCases) { tab in
                    root(for: tab)
                        .opacity(tab == selection ? 1 : 0)
                        .zIndex(tab == selection ? 1 : 0)
                        .allowsHitTesting(tab == selection)
                }
            }

            CustomTabBar(selection: $selection)
        }
        .accentColor(settings.accentColor)
    }

    @ViewBuilder
    private func root(for tab: Tab) -> some View {
        switch tab {
        case .dashboard:
            NavigationView { DashboardView() }.navigationViewStyle(StackNavigationViewStyle())
        case .care:
            NavigationView { SectionHub(title: "Care Logs",
                                        subtitle: "Daily flock care & checks",
                                        routes: [.quickAdd, .water, .health, .cleaning, .checklist, .feed]) }
                .navigationViewStyle(StackNavigationViewStyle())
        case .routes:
            NavigationView { SectionHub(title: "Routes",
                                        subtitle: "Walk-throughs & transport",
                                        routes: [.route, .transport]) }
                .navigationViewStyle(StackNavigationViewStyle())
        case .inventory:
            NavigationView { SectionHub(title: "Inventory",
                                        subtitle: "Supplies, costs & tasks",
                                        routes: [.inventory, .cost, .tasks, .reminders, .notes, .photos]) }
                .navigationViewStyle(StackNavigationViewStyle())
        case .insights:
            NavigationView { SectionHub(title: "Insights",
                                        subtitle: "Trends, reports & setup",
                                        routes: [.weekly, .trends, .report, .capacity, .risks, .dailyReview, .groups, .zones, .settings]) }
                .navigationViewStyle(StackNavigationViewStyle())
        }
    }
}

// MARK: - Custom tab bar

struct CustomTabBar: View {
    @Binding var selection: Tab
    @EnvironmentObject private var settings: AppSettings
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { tab in
                Button {
                    settings.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = tab }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if selection == tab {
                                Capsule()
                                    .fill(settings.accentColor.opacity(0.16))
                                    .matchedGeometryEffect(id: "tabpill", in: ns)
                                    .frame(width: 54, height: 32)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundColor(selection == tab ? settings.accentColor : Palette.tertiary)
                                .scaleEffect(selection == tab ? 1.05 : 1)
                        }
                        .frame(height: 32)
                        Text(tab.title)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(selection == tab ? settings.accentColor : Palette.tertiary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressableStyle(scale: 0.9))
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(
            Palette.surface
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(0.1), radius: 16, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Feature catalog (shared metadata + destinations)

struct Feature: Identifiable {
    let route: AppRoute
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    var id: String { route.rawValue }
}

enum FeatureCatalog {
    static let all: [Feature] = [
        Feature(route: .quickAdd,   title: "Quick Add",         subtitle: "New farm entry",        icon: "plus.circle.fill",        color: Palette.meadow),
        Feature(route: .water,      title: "Water & Heat",      subtitle: "Drinkers & ventilation", icon: "drop.fill",               color: Palette.sky),
        Feature(route: .health,     title: "Observation Log",   subtitle: "Activity & appetite",    icon: "eye.fill",                color: Palette.berry),
        Feature(route: .cleaning,   title: "Clean Plan",        subtitle: "Litter & sanitation",    icon: "sparkles",                color: Palette.meadow),
        Feature(route: .checklist,  title: "Daily Checklist",   subtitle: "Morning / evening",      icon: "checklist",               color: Palette.leaf),
        Feature(route: .feed,       title: "Feed Portions",     subtitle: "Plan & stock",           icon: "fork.knife",              color: Palette.straw),
        Feature(route: .route,      title: "Care Route",        subtitle: "Walk-through order",     icon: "point.topleft.down.curvedto.point.bottomright.up", color: Palette.meadowDeep),
        Feature(route: .transport,  title: "Transit Checklist", subtitle: "Crates & loading",       icon: "shippingbox.fill",        color: Palette.clay),
        Feature(route: .inventory,  title: "Supplies",          subtitle: "Stock & low alerts",     icon: "archivebox.fill",         color: Palette.clay),
        Feature(route: .cost,       title: "Farm Costs",        subtitle: "Spending by category",   icon: "dollarsign.circle.fill",  color: Palette.straw),
        Feature(route: .tasks,      title: "Farm Tasks",        subtitle: "Priorities & due dates", icon: "checkmark.square.fill",   color: Palette.sky),
        Feature(route: .reminders,  title: "Local Reminders",   subtitle: "Gentle prompts",         icon: "bell.fill",               color: Palette.straw),
        Feature(route: .notes,      title: "Structured Notes",  subtitle: "Tagged context cards",   icon: "note.text",               color: Palette.slate),
        Feature(route: .photos,     title: "Photo Notes",       subtitle: "Mark problem areas",     icon: "photo.fill",              color: Palette.berry),
        Feature(route: .risks,      title: "Farm Alerts",       subtitle: "Risks to review",        icon: "exclamationmark.triangle.fill", color: Palette.danger),
        Feature(route: .dailyReview,title: "End of Day",        subtitle: "Review & close day",     icon: "moon.stars.fill",         color: Palette.berry),
        Feature(route: .weekly,     title: "Weekly Trends",     subtitle: "Care & cost charts",     icon: "chart.bar.fill",          color: Palette.meadow),
        Feature(route: .trends,     title: "Compare Groups",    subtitle: "Side-by-side load",      icon: "chart.bar.doc.horizontal", color: Palette.sky),
        Feature(route: .report,     title: "Farm Report",       subtitle: "Build & export",         icon: "doc.text.fill",           color: Palette.meadowDeep),
        Feature(route: .capacity,   title: "Space & Perch",     subtitle: "Capacity calculator",    icon: "ruler.fill",              color: Palette.clay),
        Feature(route: .groups,     title: "Bird Groups",       subtitle: "Counts & markers",       icon: "bird.fill",               color: Palette.straw),
        Feature(route: .zones,      title: "Farm Zones",        subtitle: "Coops, yard, aviary",    icon: "map.fill",                color: Palette.meadow),
        Feature(route: .settings,   title: "App Preferences",   subtitle: "Units, theme, data",     icon: "gearshape.fill",          color: Palette.slate)
    ]

    static func feature(_ route: AppRoute) -> Feature {
        all.first { $0.route == route } ?? all[0]
    }

    @ViewBuilder
    static func destination(_ route: AppRoute) -> some View {
        switch route {
        case .dashboard:   DashboardView()
        case .water:       WaterLogView()
        case .health:      HealthObservationView()
        case .cleaning:    CleaningScheduleView()
        case .route:       RoutePlannerView()
        case .transport:   TransportPrepView()
        case .inventory:   InventoryShelfView()
        case .cost:        CostTrackerView()
        case .tasks:       TaskBoardView()
        case .reminders:   ReminderQueueView()
        case .notes:       NotesBoardView()
        case .photos:      PhotoMarkupView()
        case .risks:       RiskFlagsView()
        case .dailyReview: DailyReviewView()
        case .weekly:      WeeklyAnalyticsView()
        case .trends:      TrendCompareView()
        case .report:      ReportBuilderView()
        case .quickAdd:    QuickAddView()
        case .groups:      GroupBuilderView()
        case .zones:       CoopZonesView()
        case .capacity:    CapacityCalculatorView()
        case .checklist:   DailyCareChecklistView()
        case .feed:        FeedPlannerView()
        case .settings:    SettingsView()
        }
    }
}

// MARK: - Section hub (list of feature rows)

struct SectionHub: View {
    var title: String
    var subtitle: String
    var routes: [AppRoute]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                ForEach(routes, id: \.self) { route in
                    let f = FeatureCatalog.feature(route)
                    NavigationLink(destination: FeatureCatalog.destination(route)) {
                        RowCard(systemImage: f.icon, iconColor: f.color,
                                title: f.title, subtitle: f.subtitle) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Palette.tertiary)
                        }
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(title)
    }
}

// MARK: - Shared screen scaffold

/// Standard scrollable screen with a styled large header and two action slots.
struct ScreenScaffold<Content: View>: View {
    var title: String
    var subtitle: String
    var icon: String
    var color: Color
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    IconBadge(systemImage: icon, color: color, size: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.label)
                        Text(subtitle).font(.system(size: 14, design: .rounded))
                            .foregroundColor(Palette.secondary)
                    }
                    Spacer()
                }
                .padding(.top, 4)

                content
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}
