//
//  Components.swift
//  NestGuard
//
//  Reusable component library — custom buttons, cards, fields, chips, tiles,
//  rings and empty states. Used everywhere so no screen relies on plain
//  default SwiftUI styling.
//

import SwiftUI

// MARK: - Button styles

/// Spring scale-on-press used by every interactive surface.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Filled gradient pill — the main call-to-action.
struct PrimaryButton: View {
    var title: String
    var systemImage: String? = nil
    var color: Color? = nil
    var fill = true
    var action: () -> Void

    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Button {
            settings.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                if let systemImage = systemImage {
                    Image(systemName: systemImage).font(.system(size: 16, weight: .bold))
                }
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundColor(fill ? .white : (color ?? settings.accentColor))
            .background(
                Group {
                    if fill {
                        Gradients.accent(color ?? settings.accentColor)
                    } else {
                        (color ?? settings.accentColor).opacity(0.12)
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke((color ?? settings.accentColor).opacity(fill ? 0 : 0.4), lineWidth: 1.2)
            )
            .shadow(color: fill ? (color ?? settings.accentColor).opacity(0.35) : .clear,
                    radius: 10, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}

/// Compact tinted capsule button used inside cards / toolbars.
struct ChipButton: View {
    var title: String
    var systemImage: String? = nil
    var color: Color
    var action: () -> Void
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Button {
            settings.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                if let systemImage = systemImage {
                    Image(systemName: systemImage).font(.system(size: 13, weight: .bold))
                }
                Text(title).font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
            .foregroundColor(color)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Card container

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
            .shadow(color: Metrics.cardShadow, radius: 12, x: 0, y: 6)
    }
}

extension View {
    func cardSurface(_ padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
            .shadow(color: Metrics.cardShadow, radius: 12, x: 0, y: 6)
    }
}

// MARK: - Icon badge

struct IconBadge: View {
    var systemImage: String
    var color: Color
    var size: CGFloat = 42
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(color.opacity(0.16))
            Image(systemName: systemImage)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    var title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let systemImage = systemImage {
                Image(systemName: systemImage).foregroundColor(Palette.secondary)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label)
                if let subtitle = subtitle {
                    Text(subtitle).font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(Palette.secondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    var value: String
    var label: String
    var systemImage: String
    var color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            IconBadge(systemImage: systemImage, color: color, size: 36)
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(Palette.label)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(Palette.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(14)
    }
}

// MARK: - Tag chip

struct TagChip: View {
    var text: String
    var color: Color = Palette.slate
    var filled = false
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .padding(.horizontal, 10).padding(.vertical, 5)
            .foregroundColor(filled ? .white : color)
            .background(filled ? color : color.opacity(0.15))
            .clipShape(Capsule())
    }
}

// MARK: - Segmented chips (custom Picker replacement)

struct SegmentedChips<T: Hashable>: View {
    var items: [T]
    var label: (T) -> String
    @Binding var selection: T
    var color: Color
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    let isOn = item == selection
                    Button {
                        settings.tap()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            selection = item
                        }
                    } label: {
                        Text(label(item))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .foregroundColor(isOn ? .white : Palette.secondary)
                            .background(isOn ? color : Palette.surfaceAlt)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 1)
        }
    }
}

// MARK: - Styled text field

struct NGField: View {
    var title: String
    var placeholder: String = ""
    @Binding var text: String
    var systemImage: String? = nil
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            HStack(spacing: 10) {
                if let systemImage = systemImage {
                    Image(systemName: systemImage).foregroundColor(Palette.secondary)
                }
                TextField(placeholder, text: $text)
                    .font(.system(size: 16, design: .rounded))
                    .keyboardType(keyboard)
            }
            .padding(.horizontal, 14).padding(.vertical, 13)
            .background(Palette.surfaceAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

/// Numeric field bound to a Double.
struct NGNumberField: View {
    var title: String
    @Binding var value: Double
    var systemImage: String? = nil
    var suffix: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            HStack(spacing: 10) {
                if let systemImage = systemImage {
                    Image(systemName: systemImage).foregroundColor(Palette.secondary)
                }
                TextField("0", value: $value, formatter: Self.formatter)
                    .font(.system(size: 16, design: .rounded))
                    .keyboardType(.decimalPad)
                if !suffix.isEmpty {
                    Text(suffix).font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.tertiary)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 13)
            .background(Palette.surfaceAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        return f
    }()
}

// MARK: - Progress ring

struct ProgressRing: View {
    var progress: Double          // 0...1
    var color: Color
    var lineWidth: CGFloat = 10
    var size: CGFloat = 92
    var label: String? = nil

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.16), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(
                    AngularGradient(gradient: Gradient(colors: [color.opacity(0.7), color]),
                                    center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
            VStack(spacing: 0) {
                Text("\(Int((min(max(progress, 0), 1)) * 100))%")
                    .font(.system(size: size * 0.24, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label)
                if let label = label {
                    Text(label).font(.system(size: size * 0.13, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.secondary)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    var systemImage: String
    var title: String
    var message: String
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(Palette.surfaceAlt).frame(width: 92, height: 92)
                Image(systemName: systemImage)
                    .font(.system(size: 38, weight: .light))
                    .foregroundColor(Palette.tertiary)
            }
            Text(title).font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.label)
            Text(message).font(.system(size: 14, design: .rounded))
                .foregroundColor(Palette.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
    }
}

// MARK: - Row card (tappable list row)

struct RowCard<Trailing: View>: View {
    var systemImage: String
    var iconColor: Color
    var title: String
    var subtitle: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 13) {
            IconBadge(systemImage: systemImage, color: iconColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.label)
                    .lineLimit(1)
                if let subtitle = subtitle, !subtitle.isEmpty {
                    Text(subtitle).font(.system(size: 13, design: .rounded))
                        .foregroundColor(Palette.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 6)
            trailing
        }
        .cardSurface(14)
    }
}

// MARK: - Toast / confirmation overlay

struct ConfirmationToast: View {
    var text: String
    var systemImage: String = "checkmark.circle.fill"
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage).font(.system(size: 18, weight: .bold))
            Text(text).font(.system(size: 15, weight: .semibold, design: .rounded))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18).padding(.vertical, 13)
        .background(Palette.meadowDeep)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
        // Every toast lives inside a tab root, and the tab bar is drawn over
        // those — clear it so a confirmation is never half-hidden behind it.
        .padding(.bottom, 110)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Attaches a transient confirmation toast driven by a String? binding.
/// The toast clears itself so a confirmation never lingers on a tab root the
/// user stays on; a newer message always wins over an older timer.
struct ToastModifier: ViewModifier {
    @Binding var message: String?
    var duration: TimeInterval = 2.2
    @State private var generation = 0

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content
            if let message = message {
                ConfirmationToast(text: message)
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message)
        .onChange(of: message) { newValue in
            guard newValue != nil else { return }
            generation += 1
            let shown = generation
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                if shown == generation { message = nil }
            }
        }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}
