//
//  RootView.swift
//  NestGuard
//
//  App coordinator. Strict flow:
//    Splash → (unreadable store) Data Recovery
//    Splash → (first launch only) Onboarding → Main App
//    Splash → (returning user) Main App
//  No auth, no gates. Theme is applied app-wide from AppSettings. A failed
//  write to disk raises a banner over whatever is on screen.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: DataStore
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    private var unreadableReason: String? {
        if case .unreadable(let reason) = store.status { return reason }
        return nil
    }

    var body: some View {
        ZStack(alignment: .top) {
            Palette.background.ignoresSafeArea()

            if let reason = unreadableReason {
                DataRecoveryView(reason: reason)
                    .transition(.opacity)
            } else if hasCompletedOnboarding {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else {
                OnboardingView()
                    .transition(.opacity)
            }

            // Sits above every screen: the one place storage failures surface.
            if let issue = store.storageIssue, !store.storageIssueAcknowledged,
               unreadableReason == nil {
                StorageFailureBanner(title: issue.title,
                                     message: issue.detail,
                                     onRetry: { store.retryStorageOperation() },
                                     onDismiss: { store.dismissStorageIssue() })
                    .zIndex(50)
            }
        }
        .preferredColorScheme(settings.theme.colorScheme)
        .accentColor(settings.accentColor)
        .animation(.easeInOut(duration: 0.4), value: hasCompletedOnboarding)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.storageIssue)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.storageIssueAcknowledged)
    }
}
