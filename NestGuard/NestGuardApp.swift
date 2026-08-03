//
//  NestGuardApp.swift
//  NestGuard
//
//  @main entry point. Owns the two app-wide stores (preferences + data) and
//  injects them as environment objects. Applies the chosen theme everywhere.
//

import SwiftUI

@main
struct NestGuardApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings = AppSettings()
    @StateObject private var store = DataStore()

    init() { Self.configureAppearance() }

    var body: some Scene {
        WindowGroup {
            WrapperRootView()
                .environmentObject(settings)
                .environmentObject(store)
        }
    }

    /// Styles the system navigation bar to match the rounded design system.
    static func configureAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemGroupedBackground
        appearance.shadowColor = .clear
        appearance.largeTitleTextAttributes = [
            .font: roundedFont(32, .heavy),
            .foregroundColor: UIColor.label
        ]
        appearance.titleTextAttributes = [
            .font: roundedFont(17, .semibold),
            .foregroundColor: UIColor.label
        ]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
    }

    private static func roundedFont(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }
}
