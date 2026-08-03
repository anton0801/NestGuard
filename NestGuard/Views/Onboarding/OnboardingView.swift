//
//  OnboardingView.swift
//  NestGuard
//
//  Three-screen onboarding. Each screen has a unique illustrated scene and a
//  distinct interactive element:
//    1. Quick Start  — tap the coop to burst feathers (tap gesture).
//    2. Coop Zones   — drag a card carousel to pick & add zones (drag gesture).
//    3. Smart Reminders — scroll-driven parallax scene + reminder toggles.
//  Completion is saved to @AppStorage("hasCompletedOnboarding"); looping
//  animations are reset on disappear.
//

import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var done = false
    @State private var page = 0

    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Gradients.farmSky(scheme).ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.meadowDeep)
                        .padding(.horizontal, 20).padding(.top, 12)
                }

                TabView(selection: $page) {
                    OnboardingQuickStart().tag(0)
                    OnboardingZones().tag(1)
                    OnboardingReminders().tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // Dots + Next
                VStack(spacing: 18) {
                    HStack(spacing: 8) {
                        ForEach(0..<3) { i in
                            Capsule()
                                .fill(i == page ? Palette.meadow : Palette.meadow.opacity(0.25))
                                .frame(width: i == page ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                        }
                    }
                    PrimaryButton(title: page == 2 ? "Enable Local Reminders" : (page == 1 ? "Add Zones" : "Begin"),
                                  systemImage: page == 2 ? "bell.fill" : "arrow.right") {
                        if page < 2 {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
                        } else {
                            NotificationManager.shared.requestAuthorization { granted in
                                settings.notificationsEnabled = granted
                                if granted {
                                    NotificationManager.shared.reschedule(all: store.reminders, enabled: true)
                                }
                                finish()
                            }
                        }
                    }
                    .padding(.horizontal, 28)
                }
                .padding(.bottom, 30)
            }
        }
    }

    private func finish() {
        settings.success()
        withAnimation(.easeInOut) { done = true }
    }
}

// MARK: - Screen 1: Quick Start (tap to burst)

private struct OnboardingQuickStart: View {
    @State private var burstToken = 0
    @State private var bob = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle().fill(Palette.straw.opacity(0.18)).frame(width: 220, height: 220)
                Circle().fill(Palette.meadow.opacity(0.12)).frame(width: 160, height: 160)

                // Feather burst recreated on each tap so the animation restarts.
                ParticleBurst().id(burstToken)

                Image(systemName: "house.fill")
                    .font(.system(size: 78, weight: .semibold))
                    .foregroundColor(Palette.meadowDeep)
                    .offset(y: bob ? -6 : 6)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: bob)
                    .scaleEffect(burstToken > 0 ? 1.0 : 1.0)
                    .onTapGesture { burstToken += 1 }
            }
            .frame(height: 240)

            VStack(spacing: 12) {
                Text("Track birds without paperwork")
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Palette.ink)
                    .padding(.horizontal, 24)
                Text("NestGuard is a local utility — no account, no sign-up. Every record stays on this device. Tap the coop to say hello.")
                    .font(.system(size: 15, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Palette.meadowDeep.opacity(0.75))
                    .padding(.horizontal, 30)
            }
            Spacer()
        }
        .onAppear { bob = true }
        .onDisappear { bob = false }
    }
}

private struct ParticleBurst: View {
    @State private var go = false
    private let count = 14
    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                let angle = Double(i) / Double(count) * 2 * .pi
                Image(systemName: "leaf.fill")
                    .font(.system(size: CGFloat(10 + (i % 3) * 4)))
                    .foregroundColor([Palette.leaf, Palette.straw, Palette.meadow][i % 3])
                    .offset(x: go ? CGFloat(cos(angle)) * 130 : 0,
                            y: go ? CGFloat(sin(angle)) * 130 : 0)
                    .opacity(go ? 0 : 1)
                    .rotationEffect(.degrees(go ? 180 : 0))
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { go = true }
        }
    }
}

// MARK: - Screen 2: Coop Zones (drag carousel + add)

private struct OnboardingZones: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings

    private let presets: [(String, ZoneKind, String)] = [
        ("Main Coop", .coop, "4C8C5A"),
        ("Yard", .yard, "7FB069"),
        ("Aviary", .aviary, "3E8EA8"),
        ("Transit Area", .transit, "C97B4A")
    ]

    @State private var index = 0
    @State private var drag: CGFloat = 0

    private let cardWidth: CGFloat = 180
    private let spacing: CGFloat = 18

    private func isAdded(_ name: String) -> Bool { store.zones.contains { $0.name == name } }

    var body: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 8)
            VStack(spacing: 10) {
                Text("Name the places you check")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Palette.ink)
                    .padding(.horizontal, 24)
                Text("Drag through the zones, then tap to add. Zones power your filters, routes and analytics.")
                    .font(.system(size: 14, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Palette.meadowDeep.opacity(0.75))
                    .padding(.horizontal, 30)
            }

            // Draggable carousel
            GeometryReader { geo in
                let total = cardWidth + spacing
                let center = geo.size.width / 2
                ZStack {
                    ForEach(Array(presets.enumerated()), id: \.offset) { i, preset in
                        let offsetFromCenter = CGFloat(i - index) * total + drag
                        let distance = abs(offsetFromCenter)
                        let scale = max(0.8, 1.05 - distance / 900)
                        ZoneCard(name: preset.0, kind: preset.1, hex: preset.2,
                                 added: isAdded(preset.0))
                            .frame(width: cardWidth, height: 210)
                            .scaleEffect(scale)
                            .opacity(Double(max(0.35, 1 - distance / 600)))
                            .offset(x: offsetFromCenter)
                            .zIndex(distance < total / 2 ? 1 : 0)
                            .onTapGesture {
                                if distance < total / 2 { addCurrent() }
                            }
                    }
                }
                .frame(width: geo.size.width, height: 230)
                .position(x: center, y: 115)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { drag = $0.translation.width }
                        .onEnded { value in
                            let threshold = total / 3
                            var newIndex = index
                            if value.translation.width < -threshold { newIndex = min(index + 1, presets.count - 1) }
                            else if value.translation.width > threshold { newIndex = max(index - 1, 0) }
                            settings.tap()
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                                index = newIndex
                                drag = 0
                            }
                        }
                )
            }
            .frame(height: 230)

            ChipButton(title: isAdded(presets[index].0) ? "Already added" : "Tap card to add \(presets[index].0)",
                       systemImage: isAdded(presets[index].0) ? "checkmark.circle.fill" : "plus.circle.fill",
                       color: Palette.meadow) {
                addCurrent()
            }

            Text("\(store.zones.count) zones on your farm")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(Palette.meadowDeep.opacity(0.7))
            Spacer(minLength: 8)
        }
    }

    private func addCurrent() {
        let preset = presets[index]
        guard !isAdded(preset.0) else { settings.tap(); return }
        let zone = Zone(name: preset.0, kind: preset.1, order: store.zones.count, colorHex: preset.2)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            store.zones.append(zone)
        }
        settings.success()
    }
}

private struct ZoneCard: View {
    var name: String
    var kind: ZoneKind
    var hex: String
    var added: Bool
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().fill(Color(hex: hex).opacity(0.18)).frame(width: 86, height: 86)
                Image(systemName: kind.symbol)
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundColor(Color(hex: hex))
            }
            Text(name).font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(Palette.label)
            if added {
                TagChip(text: "Added", color: Palette.meadow, filled: true)
            } else {
                TagChip(text: kind.label, color: Color(hex: hex))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 14, y: 8)
    }
}

// MARK: - Screen 3: Smart Reminders (scroll-driven parallax)

private struct OnboardingReminders: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var scrollOffset: CGFloat = 0

    /// Prompts on offer. A reminder record is created only when the user turns
    /// one on — a fresh install starts with no records at all.
    private let presets: [(title: String, kind: ReminderKind, hour: Int)] = [
        ("Morning round", .morning, 7),
        ("Evening lockup", .evening, 19)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Parallax scene driven by scroll offset.
                GeometryReader { geo in
                    let minY = geo.frame(in: .named("obscroll")).minY
                    ZStack {
                        Circle().fill(Gradients.sunrise)
                            .frame(width: 120, height: 120)
                            .offset(x: -90, y: -minY * 0.25 + 6)
                        Image(systemName: "cloud.fill")
                            .font(.system(size: 54)).foregroundColor(.white.opacity(0.85))
                            .offset(x: 80 - minY * 0.2, y: -10)
                        Image(systemName: "cloud.fill")
                            .font(.system(size: 38)).foregroundColor(.white.opacity(0.7))
                            .offset(x: -40 + minY * 0.15, y: 30)
                        Image(systemName: "house.fill")
                            .font(.system(size: 64, weight: .semibold))
                            .foregroundColor(Palette.meadowDeep)
                            .offset(y: 36 - minY * 0.05)
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(height: 180)
                .coordinateSpace(name: "obscroll")

                VStack(spacing: 10) {
                    Text("Choose gentle farm prompts")
                        .font(.system(size: 25, weight: .heavy, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundColor(Palette.ink)
                    Text("Local reminders nudge you for the morning and evening round. They run entirely on-device.")
                        .font(.system(size: 14, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundColor(Palette.meadowDeep.opacity(0.75))
                        .padding(.horizontal, 24)
                }

                VStack(spacing: 12) {
                    ForEach(presets, id: \.kind) { preset in
                        ReminderPresetRow(title: preset.title,
                                          kind: preset.kind,
                                          time: String(format: "%02d:00", preset.hour),
                                          isOn: Binding(get: { isOn(preset.kind) },
                                                        set: { toggle(preset, on: $0) }))
                    }
                }
                .padding(.horizontal, 20)

                Text("You can change these any time in Local Reminders.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(Palette.meadowDeep.opacity(0.6))
                    .padding(.bottom, 8)
            }
            .padding(.top, 8)
        }
        .coordinateSpace(name: "obscroll")
    }

    private func isOn(_ kind: ReminderKind) -> Bool {
        store.reminders.contains { $0.kind == kind && $0.enabled }
    }

    private func toggle(_ preset: (title: String, kind: ReminderKind, hour: Int), on: Bool) {
        settings.tap()
        if let idx = store.reminders.firstIndex(where: { $0.kind == preset.kind }) {
            store.reminders[idx].enabled = on
        } else if on {
            store.reminders.append(Reminder(title: preset.title, kind: preset.kind,
                                            hour: preset.hour, minute: 0, enabled: true))
        }
    }
}

private struct ReminderPresetRow: View {
    var title: String
    var kind: ReminderKind
    var time: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: kind.symbol, color: Palette.straw)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label)
                Text("at \(time)").font(.system(size: 13, design: .rounded))
                    .foregroundColor(Palette.secondary)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Palette.meadow))
        }
        .padding(14)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
