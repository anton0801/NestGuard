//
//  LaunchView.swift
//  NestGuard
//
//  Thematic animated splash. Three simultaneously animated layers:
//   1. Background — a soft farm-sky gradient that shifts/breathes.
//   2. Midground — pulsing concentric "nest zone" rings + drifting feathers.
//   3. Foreground — the NestGuard shield logo + title with a spring entrance.
//
//  A single coordinator (one timer chain) drives the staged sequence and the
//  designed exit (logo scales up & fades). All looping animations are reset in
//  .onDisappear so nothing leaks into the main app.
//

import SwiftUI

struct LaunchView: View {

    // Layer state flags
    @State private var isVisible = true
    @State private var bgIn = false            // background build-in / breathe
    @State private var ringPulse = false       // nest rings expand loop
    @State private var feathersDrift = false    // drifting feathers loop
    @State private var logoIn = false          // foreground logo entrance
    @State private var exiting = false         // designed exit transition

    @Environment(\.colorScheme) private var scheme

    // Deterministic feather layout (no per-frame randomness).
    private let feathers: [Feather] = [
        Feather(x: 0.16, baseY: 0.20, size: 26, delay: 0.0, duration: 6.5, angle: -18),
        Feather(x: 0.78, baseY: 0.16, size: 32, delay: 0.8, duration: 7.5, angle: 22),
        Feather(x: 0.30, baseY: 0.72, size: 22, delay: 1.6, duration: 6.0, angle: -8),
        Feather(x: 0.85, baseY: 0.66, size: 28, delay: 0.4, duration: 8.0, angle: 30),
        Feather(x: 0.55, baseY: 0.30, size: 18, delay: 2.0, duration: 7.0, angle: 12),
        Feather(x: 0.10, baseY: 0.55, size: 20, delay: 1.2, duration: 6.8, angle: -26)
    ]

    var body: some View {
        ZStack {
            // ---- Layer 1: background gradient that breathes ----
            Image(.bg)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
                .clipped()
                .blur(radius: 5)
                .opacity(0.15)
                .background(.black.opacity(0.5))
            // ---- Layer 2a: pulsing concentric nest-zone rings ----
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Palette.meadow.opacity(0.35 - Double(i) * 0.1),
                                lineWidth: 2)
                        .frame(width: 150 + CGFloat(i) * 90, height: 150 + CGFloat(i) * 90)
                        .scaleEffect(ringPulse ? 1.18 : 0.85)
                        .opacity(ringPulse ? 0.0 : 0.9)
                        .animation(
                            .easeOut(duration: 2.6)
                                .repeatForever(autoreverses: false)
                                .delay(Double(i) * 0.7),
                            value: ringPulse)
                }
            }

            // ---- Layer 2b: drifting feathers ----
            GeometryReader { geo in
                ForEach(feathers) { feather in
                    Image(systemName: "leaf.fill")
                        .font(.system(size: feather.size, weight: .regular))
                        .foregroundColor(Palette.leaf.opacity(0.55))
                        .rotationEffect(.degrees(feather.angle + (feathersDrift ? 14 : -14)))
                        .position(
                            x: geo.size.width * feather.x,
                            y: geo.size.height * feather.baseY + (feathersDrift ? 26 : -26))
                        .animation(
                            .easeInOut(duration: feather.duration)
                                .repeatForever(autoreverses: true)
                                .delay(feather.delay),
                            value: feathersDrift)
                }
            }
            .ignoresSafeArea()

            // ---- Layer 3: foreground logo + title ----
            VStack(spacing: 22) {
                NestLogo()
                    .frame(width: 132, height: 132)
                    .scaleEffect(exiting ? 1.5 : (logoIn ? 1.0 : 0.5))
                    .opacity(exiting ? 0 : (logoIn ? 1 : 0))
                    .animation(.spring(response: 0.6, dampingFraction: 0.6), value: logoIn)
                    .animation(.easeIn(duration: 0.45), value: exiting)

                VStack(spacing: 6) {
                    Text("NestGuard")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.ink)
                }
                .opacity(exiting ? 0 : (logoIn ? 1 : 0))
                .offset(y: logoIn ? 0 : 16)
                .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1), value: logoIn)
                .animation(.easeIn(duration: 0.4), value: exiting)
            }
        }
        .onAppear { startSequence() }
        .onDisappear { stopAll() }
    }

    // MARK: - Coordinator

    private func startSequence() {
        isVisible = true
        // Phase 1 (0–0.6s): background builds & begins breathing.
        bgIn = true
        // Phase 2 (0.6–1.4s): start the midground loops.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard isVisible else { return }
            ringPulse = true
            feathersDrift = true
        }
        // Phase 3 (1.4–2.2s): logo spring entrance.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            guard isVisible else { return }
            logoIn = true
        }
        // После entrance-анимации остаёмся в idle-состоянии, пока Wrapper не
        // закончит AppsFlyer/конфиг и сам не сменит фазу запуска.
    }

    /// Reset every looping flag so animations don't continue in the background.
    private func stopAll() {
        isVisible = false
        bgIn = false
        ringPulse = false
        feathersDrift = false
        logoIn = false
        exiting = false
    }
}

private struct Feather: Identifiable {
    let id = UUID()
    let x: CGFloat
    let baseY: CGFloat
    let size: CGFloat
    let delay: Double
    let duration: Double
    let angle: Double
}

/// The brand mark: a meadow shield holding a nest of eggs with a guard tick.
struct NestLogo: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Gradients.meadow)
                .shadow(color: Palette.meadowDeep.opacity(0.4), radius: 14, x: 0, y: 8)

            // Nest rings
            Circle().stroke(Color.white.opacity(0.18), lineWidth: 2).frame(width: 96, height: 96)
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 2).frame(width: 70, height: 70)

            // Nest of eggs
            HStack(spacing: -8) {
                Egg().fill(Color.white.opacity(0.95)).frame(width: 24, height: 32).rotationEffect(.degrees(-14))
                Egg().fill(Color(hex: "FFF3D6")).frame(width: 28, height: 38)
                Egg().fill(Color.white.opacity(0.95)).frame(width: 24, height: 32).rotationEffect(.degrees(14))
            }
            .offset(y: 6)

            // Guard tick
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(Palette.straw)
                .offset(x: 36, y: -36)
                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
        }
    }
}

/// Simple egg shape (a squashed teardrop) for the logo.
struct Egg: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.minX - w * 0.05, y: h * 0.45),
                   control2: CGPoint(x: rect.minX + w * 0.1, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.maxX - w * 0.1, y: rect.maxY),
                   control2: CGPoint(x: rect.maxX + w * 0.05, y: h * 0.45))
        p.closeSubpath()
        return p
    }
}
