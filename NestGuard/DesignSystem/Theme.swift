//
//  Theme.swift
//  NestGuard
//
//  Colour palette, hex initialiser, gradients and typography helpers.
//  Calm natural farm-dashboard palette: meadow greens, clay, straw, sky.
//

import SwiftUI

// MARK: - Hex colour support

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: s).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch s.count {
        case 3: // RGB (12-bit)
            (r, g, b, a) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17, 255)
        case 6: // RGB (24-bit)
            (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8: // ARGB (32-bit)
            (r, g, b, a) = (int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF, int >> 24)
        default:
            (r, g, b, a) = (76, 140, 90, 255)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// MARK: - Palette

enum Palette {
    // Brand
    static let meadow      = Color(hex: "4C8C5A")   // primary green
    static let meadowDeep  = Color(hex: "2F6B43")
    static let leaf        = Color(hex: "7FB069")
    static let straw       = Color(hex: "E0A92E")   // sunflower / warning
    static let clay        = Color(hex: "C97B4A")
    static let sky         = Color(hex: "3E8EA8")
    static let berry       = Color(hex: "9B4D6E")
    static let danger      = Color(hex: "C0504D")

    // Neutrals tuned for the calm dashboard look
    static let ink         = Color(hex: "20302A")
    static let slate       = Color(hex: "6B7A8F")

    /// Adaptive surfaces (auto light/dark via system colours).
    static let background  = Color(UIColor.systemGroupedBackground)
    static let surface     = Color(UIColor.secondarySystemGroupedBackground)
    static let surfaceAlt  = Color(UIColor.tertiarySystemGroupedBackground)
    static let separator   = Color(UIColor.separator)
    static let label       = Color(UIColor.label)
    static let secondary   = Color(UIColor.secondaryLabel)
    static let tertiary    = Color(UIColor.tertiaryLabel)
}

// MARK: - Gradients

enum Gradients {
    static let meadow = LinearGradient(
        colors: [Color(hex: "5AA06A"), Color(hex: "3C7A4C")],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let sky = LinearGradient(
        colors: [Color(hex: "6FB7CE"), Color(hex: "3E8EA8")],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let sunrise = LinearGradient(
        colors: [Color(hex: "F2C14E"), Color(hex: "E0822E")],
        startPoint: .top, endPoint: .bottom)

    static let dusk = LinearGradient(
        colors: [Color(hex: "9B6FA0"), Color(hex: "C97B4A")],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Soft full-screen backdrop used on splash and onboarding.
    static func farmSky(_ scheme: ColorScheme) -> LinearGradient {
        scheme == .dark
        ? LinearGradient(colors: [Color(hex: "16241D"), Color(hex: "1E3A2C")],
                         startPoint: .top, endPoint: .bottom)
        : LinearGradient(colors: [Color(hex: "EAF3E6"), Color(hex: "CFE5D4"), Color(hex: "F4E9C9")],
                         startPoint: .top, endPoint: .bottom)
    }

    static func accent(_ color: Color) -> LinearGradient {
        LinearGradient(colors: [color.opacity(0.95), color.opacity(0.7)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Typography

extension Font {
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static func ngTitle() -> Font { .system(size: 26, weight: .bold, design: .rounded) }
    static func ngHeadline() -> Font { .system(size: 18, weight: .semibold, design: .rounded) }
    static func ngBody() -> Font { .system(size: 16, weight: .regular, design: .rounded) }
    static func ngCaption() -> Font { .system(size: 13, weight: .medium, design: .rounded) }
}

// MARK: - Shared metrics

enum Metrics {
    static let corner: CGFloat = 18
    static let cardCorner: CGFloat = 22
    static let spacing: CGFloat = 16
    static let cardShadow = Color.black.opacity(0.06)
}
