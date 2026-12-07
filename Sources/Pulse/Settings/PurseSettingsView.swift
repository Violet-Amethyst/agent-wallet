// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

/// The balances the user reported. Each one is a ring on the money side of
/// the rail. Pulse does not read them from a service.
struct PurseSettingsView: View {
    let settings: AppSettings
    /// One balance, when a sidebar row opened it. Nil lists every top-up.
    var focus: String? = nil

    private var entries: [PurseEntry] {
        guard let focus else { return settings.purseEntries }
        let match = settings.purseEntries.filter { $0.id == focus || $0.account.slot == focus }
        return match.isEmpty ? settings.purseEntries : match
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(localized: "These figures are what you reported. Pulse has not read them from the service.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if entries.isEmpty {
                Text(localized: "No top-ups yet.")
                    .foregroundStyle(.secondary)
            } else {
                SettingsGroup(String.localized("Top-ups")) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        if index > 0 { SettingsRowDivider() }
                        SettingsRow(entry.name, subtitle: reported(entry), icon: PurseEntry.iconResource(for: entry.id)) {
                            Text(entry.figure)
                                .foregroundStyle(.secondary)
                        }
                        if let basis = entry.ringBasis {
                            SettingsRowDivider()
                            SettingsRow(String.localized("Top-up size"), icon: PurseEntry.iconResource(for: entry.id)) {
                                Text(Self.basisText(basis, entry: entry))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func reported(_ entry: PurseEntry) -> String {
        entry.reportedAt.formatted(date: .abbreviated, time: .shortened)
    }

    private static func basisText(_ basis: Double, entry: PurseEntry) -> String {
        if entry.isCredits {
            return "\(Int(basis.rounded(.towardZero))) cr"
        }
        return ProviderUsage.CreditAmount(amount: basis, currency: entry.currency).railText()
    }
}
