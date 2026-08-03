//
//  NavButton.swift
//  NestGuard
//
//  A NavigationLink styled to look exactly like PrimaryButton, so navigation
//  actions match the rest of the design system.
//

import SwiftUI

struct NavButton<Destination: View>: View {
    var title: String
    var systemImage: String? = nil
    var color: Color? = nil
    var fill = true
    var destination: Destination

    @EnvironmentObject private var settings: AppSettings

    init(_ title: String, systemImage: String? = nil, color: Color? = nil,
         fill: Bool = true, @ViewBuilder destination: () -> Destination) {
        self.title = title
        self.systemImage = systemImage
        self.color = color
        self.fill = fill
        self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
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
                    if fill { Gradients.accent(color ?? settings.accentColor) }
                    else { (color ?? settings.accentColor).opacity(0.12) }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke((color ?? settings.accentColor).opacity(fill ? 0 : 0.4), lineWidth: 1.2)
            )
            .shadow(color: fill ? (color ?? settings.accentColor).opacity(0.3) : .clear, radius: 10, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}
