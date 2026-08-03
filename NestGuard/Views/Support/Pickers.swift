//
//  Pickers.swift
//  NestGuard
//
//  Reusable menu-based pickers for zones, groups and generic enum choices.
//  Menu is available on iOS 14+, so these replace the default wheel pickers
//  with a tidy tappable field that matches the design system.
//

import SwiftUI

/// Generic labelled field that opens a menu of options.
struct MenuField<T: Hashable>: View {
    var title: String
    var systemImage: String
    var options: [T]
    var label: (T) -> String
    @Binding var selection: T

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            Menu {
                ForEach(options, id: \.self) { opt in
                    Button { selection = opt } label: {
                        if opt == selection {
                            Label(label(opt), systemImage: "checkmark")
                        } else {
                            Text(label(opt))
                        }
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: systemImage).foregroundColor(Palette.secondary)
                    Text(label(selection))
                        .font(.system(size: 16, design: .rounded))
                        .foregroundColor(Palette.label)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.tertiary)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.surfaceAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

/// Optional zone picker (nil == "No zone").
struct ZonePickerField: View {
    var title: String = "Zone"
    var zones: [Zone]
    @Binding var selection: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            Menu {
                Button { selection = nil } label: {
                    if selection == nil { Label("No zone", systemImage: "checkmark") }
                    else { Text("No zone") }
                }
                ForEach(zones) { zone in
                    Button { selection = zone.id } label: {
                        if selection == zone.id { Label(zone.name, systemImage: "checkmark") }
                        else { Text(zone.name) }
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.circle.fill").foregroundColor(Palette.secondary)
                    Text(zones.first { $0.id == selection }?.name ?? "No zone")
                        .font(.system(size: 16, design: .rounded))
                        .foregroundColor(Palette.label)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.tertiary)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.surfaceAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

/// Optional group picker (nil == "No group").
struct GroupPickerField: View {
    var title: String = "Group"
    var groups: [BirdGroup]
    @Binding var selection: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            Menu {
                Button { selection = nil } label: {
                    if selection == nil { Label("No group", systemImage: "checkmark") }
                    else { Text("No group") }
                }
                ForEach(groups) { group in
                    Button { selection = group.id } label: {
                        if selection == group.id { Label(group.name, systemImage: "checkmark") }
                        else { Text(group.name) }
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bird.fill").foregroundColor(Palette.secondary)
                    Text(groups.first { $0.id == selection }?.name ?? "No group")
                        .font(.system(size: 16, design: .rounded))
                        .foregroundColor(Palette.label)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.tertiary)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.surfaceAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

/// Colour swatch picker used by groups & zones.
struct ColorPickerStrip: View {
    @Binding var selection: String
    let palette = ["4C8C5A", "7FB069", "E0A92E", "C97B4A", "3E8EA8", "9B4D6E", "C0504D", "6B7A8F"]
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Colour marker").font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.secondary)
            HStack(spacing: 10) {
                ForEach(palette, id: \.self) { hex in
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 30, height: 30)
                        .overlay(
                            Circle().stroke(Palette.label.opacity(selection == hex ? 0.9 : 0),
                                            lineWidth: 2.5)
                        )
                        .scaleEffect(selection == hex ? 1.12 : 1)
                        .onTapGesture {
                            settings.tap()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                selection = hex
                            }
                        }
                }
            }
        }
    }
}

/// Common scaffold for an Add / Edit sheet with a title bar + save / cancel.
/// A form stays open when its save does not reach disk, so the reason is shown
/// here — the app-wide banner sits behind the sheet and would go unseen.
struct FormSheet<Content: View>: View {
    var title: String
    var saveTitle: String = "Save"
    var canSave: Bool = true
    var onCancel: () -> Void
    var onSave: () -> Void
    @ViewBuilder var content: Content
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: DataStore

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let issue = store.storageIssue { storageNotice(issue) }
                    content
                }
                .padding(20)
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { settings.tap(); onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    // Press feedback only — the success haptic belongs to the
                    // save handler, which knows whether the write landed.
                    Button(saveTitle) { settings.tap(); onSave() }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .disabled(!canSave)
                }
            }
        }
    }

    private func storageNotice(_ issue: DataStore.StorageIssue) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Palette.danger)
            VStack(alignment: .leading, spacing: 3) {
                Text(issue.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label)
                Text(issue.detail)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(Palette.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Your entries are still here — tap \(saveTitle) again once there is room.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.label)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Palette.danger.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
