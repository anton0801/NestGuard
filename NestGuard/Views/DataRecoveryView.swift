//
//  DataRecoveryView.swift
//  NestGuard
//
//  Shown instead of the app when the store file exists but could not be read.
//  Nothing is written while this screen is up, so a damaged file is never
//  overwritten behind the user's back. Two ways out: retry the read, or set the
//  damaged file aside (kept, not deleted) and continue with an empty farm.
//

import SwiftUI

struct DataRecoveryView: View {
    let reason: String

    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings

    @State private var showStartFreshAlert = false
    @State private var retryFailed = false
    /// Fixed the moment the user asks to start fresh, so the alert can name the
    /// file it keeps — this screen closes the instant the store is usable again.
    @State private var proposedBackupName = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {

                HStack(spacing: 14) {
                    IconBadge(systemImage: "exclamationmark.triangle.fill", color: Palette.danger, size: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Data file unreadable")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.label)
                        Text("Your records were not loaded")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(Palette.secondary)
                    }
                    Spacer()
                }
                .padding(.top, 12)

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("NestGuard found a saved farm on this device but could not read it. Nothing has been changed or deleted — the file is left exactly as it is until you choose what to do.")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundColor(Palette.label)
                        Divider()
                        Text("Reason")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(Palette.secondary)
                        Text(reason)
                            .font(.system(size: 13, design: .rounded))
                            .foregroundColor(Palette.tertiary)
                    }
                }

                if retryFailed {
                    Card {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.clockwise.circle.fill").foregroundColor(Palette.danger)
                            Text("Still unreadable. If you have a backup of the file, put it back in place and try again.")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(Palette.label)
                        }
                    }
                }

                if let failure = store.storageIssue {
                    Card {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "xmark.octagon.fill").foregroundColor(Palette.danger)
                            Text(failure.detail)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(Palette.label)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                PrimaryButton(title: "Try Again", systemImage: "arrow.clockwise", color: Palette.meadow) {
                    retryFailed = !store.retryLoad()
                    if !retryFailed { settings.success() }
                }
                PrimaryButton(title: "Start With an Empty Farm", systemImage: "trash",
                              color: Palette.danger, fill: false) {
                    proposedBackupName = DataStore.suggestedBackupName()
                    showStartFreshAlert = true
                }

                Text("Starting fresh does not delete the damaged file — it is renamed and kept on this device.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(Palette.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 40)
        }
        .background(Palette.background.ignoresSafeArea())
        .alert(isPresented: $showStartFreshAlert) {
            Alert(title: Text("Start with an empty farm?"),
                  message: Text("NestGuard opens with no records. Your unreadable file is not deleted — it is kept in the app's Documents folder as “\(proposedBackupName)”."),
                  primaryButton: .destructive(Text("Start Fresh")) {
                      _ = store.startFreshKeepingDamagedFile(named: proposedBackupName)
                  },
                  secondaryButton: .cancel())
        }
    }
}

// MARK: - App-wide storage failure banner

/// Persistent, non-blocking banner shown whenever storage refused something —
/// a record that never reached disk, or files that would not delete. It stays
/// put until the operation succeeds or the user dismisses it, so neither can
/// pass for a clean result.
struct StorageFailureBanner: View {
    let title: String
    let message: String
    /// Returns whether the retried operation succeeded, so the banner can react.
    var onRetry: () -> Bool
    var onDismiss: () -> Void

    @State private var retryFailed = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(retryFailed ? "Still failing — free up storage space, then try again." : message)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    Button {
                        withAnimation { retryFailed = !onRetry() }
                    } label: {
                        Text("Try Again")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Color.white.opacity(0.22))
                            .clipShape(Capsule())
                    }
                    Button(action: onDismiss) {
                        Text("Dismiss")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                    }
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Palette.danger)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        .padding(.horizontal, 14)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
