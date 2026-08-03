//
//  SettingsView.swift
//  NestGuard — Screen 24: App Preferences
//
//  Only app preferences — no account, no profile. Every control is wired to
//  AppSettings (persisted to UserDefaults) and visibly changes the app.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject private var notifications = NotificationManager.shared
    @State private var pendingAction: DataAction?
    @State private var toastMsg: String?

    private let currencies = ["$", "€", "£", "₴", "₽", "¥", "R$"]

    /// The two destructive data actions, kept in one alert (iOS 14 allows a
    /// single `alert(isPresented:)` per view).
    private enum DataAction: Identifiable {
        case loadSample, eraseAll
        var id: Int { self == .loadSample ? 0 : 1 }
    }

    var body: some View {
        ScreenScaffold(title: "App Preferences", subtitle: "Units, theme, reminders & data",
                       icon: "gearshape.fill", color: Palette.slate) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Change Units", systemImage: "ruler", color: Palette.slate) { toggleUnits() }
                PrimaryButton(title: "Load Sample Farm", systemImage: "square.stack.3d.up.fill",
                              color: Palette.meadow, fill: false) { requestSample() }
            }

            // Appearance
            SectionHeader(title: "Appearance", systemImage: "paintbrush.fill")
            Card {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Theme").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    HStack(spacing: 10) {
                        ForEach(AppTheme.allCases) { theme in
                            themeOption(theme)
                        }
                    }
                    Divider()
                    Text("Accent").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    HStack(spacing: 12) {
                        ForEach(AccentChoice.allCases) { choice in
                            Button {
                                settings.tap()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { settings.accent = choice }
                            } label: {
                                ZStack {
                                    Circle().fill(choice.color).frame(width: 34, height: 34)
                                    if settings.accent == choice {
                                        Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                                    }
                                }
                                .overlay(Circle().stroke(Palette.label.opacity(settings.accent == choice ? 0.5 : 0), lineWidth: 2))
                                .scaleEffect(settings.accent == choice ? 1.12 : 1)
                            }.buttonStyle(PressableStyle())
                        }
                        Spacer()
                    }
                    Toggle(isOn: $settings.showColorTags) {
                        Label("Show colour markers", systemImage: "circle.hexagongrid.fill")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }.toggleStyle(SwitchToggleStyle(tint: settings.accentColor))
                }
            }

            // Units
            SectionHeader(title: "Units & currency", systemImage: "ruler.fill")
            Card {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        unitOption(.metric); unitOption(.imperial)
                    }
                    Text("Affects temperature (\(settings.temperatureUnit)), weight (\(settings.weightUnit)) and length (\(settings.lengthUnit)).")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
                    Divider()
                    Text("Currency").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(currencies, id: \.self) { sym in
                                Button {
                                    settings.tap(); settings.currencySymbol = sym
                                } label: {
                                    Text(sym).font(.system(size: 16, weight: .bold, design: .rounded))
                                        .frame(width: 44, height: 44)
                                        .foregroundColor(settings.currencySymbol == sym ? .white : Palette.label)
                                        .background(settings.currencySymbol == sym ? settings.accentColor : Palette.surfaceAlt)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }.buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
            }

            // Notifications
            SectionHeader(title: "Local reminders", systemImage: "bell.fill")
            Card {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: Binding(get: { settings.notificationsEnabled },
                                         set: { newVal in handleNotifications(newVal) })) {
                        Label("Enable local notifications", systemImage: "bell.badge.fill")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }.toggleStyle(SwitchToggleStyle(tint: settings.accentColor))

                    Text(notifications.authorized
                         ? "Allowed by the system. \(store.reminders.filter { $0.enabled }.count) reminder(s) active."
                         : "Not yet allowed — toggling will request permission.")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)

                    Toggle(isOn: $settings.hapticsEnabled) {
                        Label("Haptic feedback", systemImage: "hand.tap.fill")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }.toggleStyle(SwitchToggleStyle(tint: settings.accentColor))
                }
            }

            // Data
            SectionHeader(title: "Data", systemImage: "internaldrive.fill")
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    dataRow("Birds", "\(store.totalBirds)", "bird.fill")
                    dataRow("Zones", "\(store.zones.count)", "map.fill")
                    dataRow("Care entries", "\(store.careLogs.count)", "square.and.pencil")
                    dataRow("Costs logged", "\(store.costs.count)", "dollarsign.circle.fill")
                    Divider()
                    Text("All data is stored locally on this device. No account, no sign-in, nothing leaves your phone.")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
                    Text("The sample farm is a demo you can load at any time — it replaces everything currently recorded. NestGuard never loads it on its own.")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
                    Divider()
                    ChipButton(title: "Erase All Data", systemImage: "trash", color: Palette.danger) {
                        pendingAction = .eraseAll
                    }
                }
            }

            // About
            VStack(spacing: 4) {
                NestLogo().frame(width: 54, height: 54)
                Text("NestGuard").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                Text("Version 1.0 · Offline farm utility").font(.system(size: 12, design: .rounded)).foregroundColor(Palette.tertiary)
            }
            .frame(maxWidth: .infinity).padding(.top, 8)
        }
        .toast($toastMsg)
        .onAppear { notifications.refreshStatus() }
        .alert(item: $pendingAction) { action in
            switch action {
            case .loadSample:
                return Alert(title: Text("Load the sample farm?"),
                             message: Text("This replaces all current records with the demo farm. This can't be undone."),
                             primaryButton: .destructive(Text("Load Sample")) { loadSample() },
                             secondaryButton: .cancel())
            case .eraseAll:
                return Alert(title: Text("Erase all data?"),
                             message: Text("Every zone, record and photo on this device is removed. This can't be undone."),
                             primaryButton: .destructive(Text("Erase")) { eraseAll() },
                             secondaryButton: .cancel())
            }
        }
    }

    private func themeOption(_ theme: AppTheme) -> some View {
        let on = settings.theme == theme
        return Button {
            settings.tap()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { settings.theme = theme }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: theme.symbol).font(.system(size: 22, weight: .semibold))
                    .foregroundColor(on ? .white : Palette.secondary)
                Text(theme.label).font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(on ? .white : Palette.secondary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(on ? settings.accentColor : Palette.surfaceAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }.buttonStyle(PressableStyle())
    }

    private func unitOption(_ unit: UnitSystem) -> some View {
        let on = settings.units == unit
        return Button {
            settings.tap()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { settings.units = unit }
        } label: {
            VStack(spacing: 4) {
                Text(unit.shortLabel).font(.system(size: 15, weight: .bold, design: .rounded))
                Text(unit == .metric ? "kg · °C · m" : "lb · °F · ft").font(.system(size: 11, design: .rounded))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .foregroundColor(on ? .white : Palette.secondary)
            .background(on ? settings.accentColor : Palette.surfaceAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }.buttonStyle(PressableStyle())
    }

    private func dataRow(_ label: String, _ value: String, _ icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(settings.accentColor).frame(width: 22)
            Text(label).font(.system(size: 14, design: .rounded)).foregroundColor(Palette.label)
            Spacer()
            Text(value).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(Palette.secondary)
        }
    }

    /// An empty farm has nothing to lose, so loading the demo needs no warning.
    private func requestSample() {
        if store.isEmpty { loadSample() } else { pendingAction = .loadSample }
    }

    private func loadSample() {
        switch store.loadSampleData() {
        case .notSaved:
            break                                   // nothing changed; the banner explains
        case .ok:
            syncReminders()
            settings.success(); toastMsg = "Sample farm loaded"
        case .filesLeftBehind(let count):
            syncReminders()
            toastMsg = "Loaded — \(count) old photo file\(count == 1 ? "" : "s") would not delete"
        }
    }

    private func eraseAll() {
        let result = store.eraseAllData()
        // Re-sync prompts to whatever state we ended up in, rollback included.
        syncReminders()
        switch result {
        case .ok:
            settings.success(); toastMsg = "All data erased"
        case .notSaved:
            break                                   // nothing was removed
        case .filesLeftBehind(let count):
            // Records are gone but images are not — never call that "erased".
            toastMsg = "Records erased — \(count) photo file\(count == 1 ? "" : "s") still on device"
        }
    }

    private func syncReminders() {
        NotificationManager.shared.reschedule(all: store.reminders,
                                              enabled: settings.notificationsEnabled)
    }

    private func toggleUnits() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            settings.units = settings.units == .metric ? .imperial : .metric
        }
        settings.success(); toastMsg = "Units: \(settings.units.shortLabel)"
    }

    private func handleNotifications(_ newVal: Bool) {
        settings.tap()
        if newVal {
            notifications.requestAuthorization { granted in
                settings.notificationsEnabled = granted
                guard granted else {
                    toastMsg = "Allow notifications in iOS Settings"
                    return
                }
                notifications.reschedule(all: store.reminders, enabled: true) { scheduled, requested in
                    // Say what iOS actually took, not what was asked for.
                    if scheduled < requested {
                        toastMsg = "\(scheduled) of \(requested) reminders scheduled"
                    } else {
                        toastMsg = requested == 0 ? "Reminders on" : "Reminders on — \(scheduled) scheduled"
                    }
                }
            }
        } else {
            settings.notificationsEnabled = false
            notifications.cancelAll()
            toastMsg = "Reminders off"
        }
    }
}
