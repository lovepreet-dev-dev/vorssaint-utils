// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What the data usage block counts.
enum NetworkUsageScope: String, CaseIterable {
    /// Every physical interface: Wi-Fi, Ethernet, USB tethering.
    case all
    /// Only traffic over the Wi-Fi network joined right now.
    case currentWiFi
}

/// Bytes moved in each direction.
struct NetworkUsageTotals: Codable, Equatable {
    var received: UInt64 = 0
    var sent: UInt64 = 0

    var total: UInt64 { Self.adding(received, sent) }

    mutating func add(received: UInt64, sent: UInt64) {
        self.received = Self.adding(self.received, received)
        self.sent = Self.adding(self.sent, sent)
    }

    /// Saturates instead of trapping: a total that reaches the limit stays there.
    static func adding(_ lhs: UInt64, _ rhs: UInt64) -> UInt64 {
        let sum = lhs.addingReportingOverflow(rhs)
        return sum.overflow ? UInt64.max : sum.partialValue
    }
}

/// Cumulative byte counters of one interface, as the kernel reports them.
struct NetworkInterfaceCounter: Codable, Equatable {
    var received: UInt64
    var sent: UInt64
}

/// One reading of the kernel's per-interface counters.
struct NetworkUsageReading: Equatable {
    /// When the system booted, in seconds since 1970. The interface counters
    /// start from zero at boot, so a new boot time means a fresh baseline.
    var bootTime: TimeInterval
    /// Every counted interface (physical links, not tunnels or loopback).
    var interfaces: [String: NetworkInterfaceCounter]
    /// The Wi-Fi interface, if this Mac has one ("en0" on most).
    var wifiInterface: String?
}

/// Data usage kept across launches: one total for everything and one per
/// Wi-Fi network.
///
/// The kernel's interface counters only grow between boots, so the bytes
/// moved between two readings are their difference. That difference stays
/// exact however long the gap is, as long as the Mac did not restart. Totals
/// and the last counters are stored together, which means a reading after a
/// gap (the app was quit, crashed or slept) still adds what moved meanwhile.
///
/// Wi-Fi bytes are credited to the network that was joined at the previous
/// reading, the one the interval started on. The tracker reads again whenever
/// the connection changes, so an interval rarely spans two networks.
struct NetworkUsageLedger: Codable, Equatable {
    /// Bumped when the stored shape changes in a way old data can't be read as.
    static let currentVersion = 1
    /// Boot times read a second apart can describe the same boot.
    static let bootTimeTolerance: TimeInterval = 2

    var version = NetworkUsageLedger.currentVersion
    /// When counting started, or the last reset.
    var since: Date
    var all = NetworkUsageTotals()
    /// Keyed by Wi-Fi network name.
    var networks: [String: NetworkUsageTotals] = [:]

    // The baseline the next reading is measured against.
    var lastBootTime: TimeInterval?
    var lastCounters: [String: NetworkInterfaceCounter] = [:]
    /// The Wi-Fi network joined at the last reading, nil when none or unknown.
    var lastWiFiName: String?

    init(since: Date) {
        self.since = since
    }

    func totals(forWiFi name: String) -> NetworkUsageTotals {
        networks[name] ?? NetworkUsageTotals()
    }

    /// Adds what moved since the last reading and makes `reading` the new
    /// baseline. `wifiName` is the network joined now; it is remembered for
    /// the next interval rather than credited with this one.
    mutating func record(_ reading: NetworkUsageReading, wifiName: String?) {
        defer {
            lastBootTime = reading.bootTime
            lastCounters = reading.interfaces
            lastWiFiName = wifiName
        }
        guard let lastBootTime,
              abs(lastBootTime - reading.bootTime) <= Self.bootTimeTolerance else {
            // First reading, or the Mac restarted: the counters began again
            // from zero and nothing before this point can be measured.
            return
        }

        var wifiDelta = NetworkUsageTotals()
        for (name, current) in reading.interfaces {
            guard let previous = lastCounters[name] else { continue }
            // An interface that was torn down and created again restarts its
            // counters. The bytes since then are unknown, so nothing is added.
            guard current.received >= previous.received,
                  current.sent >= previous.sent else { continue }
            let received = current.received - previous.received
            let sent = current.sent - previous.sent
            all.add(received: received, sent: sent)
            if name == reading.wifiInterface {
                wifiDelta.add(received: received, sent: sent)
            }
        }

        if let network = lastWiFiName, !network.isEmpty, wifiDelta.total > 0 {
            networks[network, default: NetworkUsageTotals()]
                .add(received: wifiDelta.received, sent: wifiDelta.sent)
        }
    }

    /// Starts counting again from zero. The baseline stays, so the next
    /// reading counts from the moment of the reset.
    mutating func reset(now: Date) {
        since = now
        all = NetworkUsageTotals()
        networks = [:]
    }

    /// The network to credit after a relaunch. If the Mac joined another
    /// network while the app was not running, the gap can't be attributed,
    /// so the remembered network is dropped and only the overall total grows.
    mutating func prepareForRelaunch(currentWiFiName: String?) {
        if lastWiFiName != currentWiFiName {
            lastWiFiName = nil
        }
    }
}

/// Reads and writes the ledger as a small JSON file. The file holds Wi-Fi
/// network names, which say where the Mac has been, so it lives in the app's
/// support folder and never in preferences: it stays out of settings export.
struct NetworkUsageStore {
    let fileURL: URL

    func load() -> NetworkUsageLedger? {
        guard let data = try? Data(contentsOf: fileURL),
              let ledger = try? JSONDecoder().decode(NetworkUsageLedger.self, from: data),
              ledger.version == NetworkUsageLedger.currentVersion else {
            return nil
        }
        return ledger
    }

    /// `container` bounds the owner-only permission fix and exists for tests.
    var container: URL? = PrivateFileStore.containerURL

    @discardableResult
    func save(_ ledger: NetworkUsageLedger) -> Bool {
        guard let data = try? JSONEncoder().encode(ledger),
              PrivateFileStore.createDirectory(at: fileURL.deletingLastPathComponent(), container: container)
        else { return false }
        return PrivateFileStore.write(data, to: fileURL)
    }
}
