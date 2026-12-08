// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// What the data usage block counts.
enum NetworkUsageScope: String, CaseIterable {
    /// Every physical interface: Wi-Fi, Ethernet, USB tethering.
    case all
    /// Only traffic over the Wi-Fi network joined right now.
    case currentWiFi
}

/// The Network card's data usage block: download and upload totals kept
/// across restarts, for everything or for the joined Wi-Fi network.
struct NetworkUsageBlock: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var tracker = NetworkUsageTracker.shared
    @ObservedObject private var location = NetworkUsageLocationAccess.shared
    @AppStorage(DefaultsKey.networkUsageScope) private var scopeRaw = NetworkUsageScope.all.rawValue
    @Binding var isVisible: Bool
    var editing: Bool
    @State private var confirmingReset = false

    private var strings: NetworkUsageStrings { FeatureStrings.networkUsage(l10n.language) }
    private var scope: NetworkUsageScope { NetworkUsageScope(rawValue: scopeRaw) ?? .all }

    var body: some View {
        if !isVisible {
            PanelHiddenItemRow(title: strings.title,
                               systemImage: "chart.bar.doc.horizontal",
                               isVisible: $isVisible)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                header
                content
            }
            .onAppear { tracker.refresh() }
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text(strings.title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.tertiary)
            Spacer(minLength: 0)
            Picker(strings.title, selection: $scopeRaw) {
                Text(strings.scopeAll).tag(NetworkUsageScope.all.rawValue)
                Text(strings.scopeWiFi).tag(NetworkUsageScope.currentWiFi.rawValue)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.mini)
            .fixedSize()
            if editing {
                PanelInlineHideButton(isVisible: $isVisible)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let ledger = tracker.ledger {
            switch scope {
            case .all:
                totalsRow(ledger.all, caption: sinceText(ledger.since))
            case .currentWiFi:
                wifiContent(ledger)
            }
        } else {
            note(l10n.s.networkMeasuring)
        }
    }

    @ViewBuilder
    private func wifiContent(_ ledger: NetworkUsageLedger) -> some View {
        switch tracker.wifi {
        case .connected(let name):
            totalsRow(ledger.totals(forWiFi: name), caption: "\(name) · \(sinceText(ledger.since))")
        case .nameHidden:
            VStack(alignment: .leading, spacing: 5) {
                note(location.isDenied ? strings.locationDenied : strings.locationNeeded)
                Button(location.canAsk ? strings.allowLocation : strings.openLocationSettings) {
                    if location.canAsk {
                        location.request()
                    } else {
                        location.openSystemSettings()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        case .notConnected, .unknown:
            note(strings.notOnWiFi)
        }
    }

    private func totalsRow(_ totals: NetworkUsageTotals, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                amount("arrow.down", totals.received, label: l10n.s.networkDownload, color: .accentColor)
                amount("arrow.up", totals.sent, label: l10n.s.networkUpload, color: .green)
                amount("sum", totals.total, label: strings.total, color: .secondary)
            }
            HStack(spacing: 6) {
                Text(caption)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                Button(strings.reset) { confirmingReset = true }
                    .buttonStyle(.borderless)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
        .confirmationDialog(strings.resetQuestion, isPresented: $confirmingReset) {
            Button(strings.reset, role: .destructive) { tracker.reset() }
        } message: {
            Text(strings.resetExplanation)
        }
    }

    private func amount(_ icon: String, _ bytes: UInt64, label: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 0) {
                Text(MetricFormat.bytes(bytes))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(label)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5))
            .foregroundStyle(.tertiary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func sinceText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: l10n.language.rawValue)
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return String(format: strings.sinceFormat, formatter.string(from: date))
    }
}
