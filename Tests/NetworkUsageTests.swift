// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

enum NetworkUsageTests {
    static func run(_ suite: TestSuite) {
        suite.run("network usage ledger counts deltas across gaps") {
            var ledger = NetworkUsageLedger(since: Date(timeIntervalSince1970: 0))
            ledger.record(reading(boot: 1_000, ["en0": (100, 50)]), wifiName: "Home")
            suite.expect(ledger.all == NetworkUsageTotals(),
                         "the first reading is only a baseline")

            ledger.record(reading(boot: 1_000.5, ["en0": (300, 80), "en5": (10, 0)]), wifiName: "Home")
            suite.expect(ledger.all == NetworkUsageTotals(received: 200, sent: 30),
                         "the next reading adds the difference; a new interface starts as a baseline")
            suite.expect(ledger.totals(forWiFi: "Home") == NetworkUsageTotals(received: 200, sent: 30),
                         "Wi-Fi bytes go to the joined network")

            ledger.record(reading(boot: 1_000, ["en0": (400, 90), "en5": (60, 5)]), wifiName: "Office")
            suite.expect(ledger.all == NetworkUsageTotals(received: 350, sent: 45),
                         "Ethernet counts toward the overall total")
            suite.expect(ledger.totals(forWiFi: "Home").received == 300
                         && ledger.totals(forWiFi: "Office").total == 0,
                         "an interval is credited to the network it started on")

            ledger.record(reading(boot: 1_000, ["en0": (500, 90), "en5": (60, 5)]), wifiName: "Office")
            suite.expect(ledger.totals(forWiFi: "Office").received == 100,
                         "the interval after a switch goes to the new network")
        }

        suite.run("network usage ledger survives resets of the counters") {
            var ledger = NetworkUsageLedger(since: Date(timeIntervalSince1970: 0))
            ledger.record(reading(boot: 1_000, ["en0": (500, 90), "en5": (60, 5)]), wifiName: "Office")
            ledger.record(reading(boot: 1_000, ["en0": (5, 1), "en5": (70, 5)]), wifiName: "Office")
            suite.expect(ledger.all == NetworkUsageTotals(received: 10, sent: 0),
                         "an interface whose counters restarted adds nothing for that interval")

            ledger.record(reading(boot: 9_000, ["en0": (1, 1), "en5": (1, 1)]), wifiName: "Office")
            suite.expect(ledger.all == NetworkUsageTotals(received: 10, sent: 0),
                         "a new boot time is a fresh baseline, not a negative or huge delta")

            ledger.record(reading(boot: 9_000, ["en0": (11, 1)]), wifiName: nil)
            suite.expect(ledger.totals(forWiFi: "Office").received == 10,
                         "counting resumes after a restart")
            ledger.record(reading(boot: 9_000, ["en0": (21, 1)]), wifiName: nil)
            suite.expect(ledger.totals(forWiFi: "Office").received == 10 && ledger.all.received == 30,
                         "without a known Wi-Fi name only the overall total grows")

            var nearlyFull = NetworkUsageTotals(received: UInt64.max - 1)
            nearlyFull.add(received: 10, sent: 0)
            suite.expect(nearlyFull.received == UInt64.max, "totals saturate instead of trapping")
        }

        suite.run("network usage ledger resets and relaunches") {
            var ledger = NetworkUsageLedger(since: Date(timeIntervalSince1970: 0))
            ledger.record(reading(boot: 1_000, ["en0": (10, 10)]), wifiName: "Home")
            ledger.record(reading(boot: 1_000, ["en0": (20, 20)]), wifiName: "Home")
            ledger.reset(now: Date(timeIntervalSince1970: 5))
            suite.expect(ledger.all.total == 0 && ledger.networks.isEmpty
                         && ledger.since == Date(timeIntervalSince1970: 5),
                         "a reset clears every total and restarts the date")
            ledger.record(reading(boot: 1_000, ["en0": (31, 22)]), wifiName: "Home")
            suite.expect(ledger.all == NetworkUsageTotals(received: 11, sent: 2),
                         "a reset keeps the baseline, so counting continues from that moment")

            var sameNetwork = ledger
            sameNetwork.prepareForRelaunch(currentWiFiName: "Home")
            suite.expect(sameNetwork.lastWiFiName == "Home",
                         "a relaunch on the same network keeps crediting it with the gap")
            ledger.prepareForRelaunch(currentWiFiName: "Cafe")
            suite.expect(ledger.lastWiFiName == nil,
                         "a relaunch on another network credits the gap only to the overall total")
        }

        suite.run("network usage store round trips privately") {
            let root = FileManager.default.temporaryDirectory
                .appendingPathComponent("vorss.tests.network-usage-\(UUID().uuidString)", isDirectory: true)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = NetworkUsageStore(fileURL: root.appendingPathComponent("nested/NetworkUsage.json"),
                                          container: root)
            suite.expect(store.load() == nil, "a missing file loads as nothing")

            var ledger = NetworkUsageLedger(since: Date(timeIntervalSince1970: 100))
            ledger.record(reading(boot: 1_000, ["en0": (1, 1)]), wifiName: "Home")
            ledger.record(reading(boot: 1_000, ["en0": (9, 3)]), wifiName: "Home")
            suite.expect(store.save(ledger), "the ledger saves")
            suite.expect(store.load() == ledger, "the saved ledger loads back unchanged")

            let attributes = try? FileManager.default.attributesOfItem(atPath: store.fileURL.path)
            let mode = (attributes?[.posixPermissions] as? NSNumber)?.intValue
            suite.expect(mode == 0o600, "the file holding Wi-Fi names is readable only by its owner")

            try? Data("not json".utf8).write(to: store.fileURL)
            suite.expect(store.load() == nil, "a damaged file loads as nothing instead of failing")
        }

        suite.run("network usage preferences") {
            let registered = Defaults.registeredDefaults
            let exported = SettingsBackupSupport.exportKeys()
            suite.expect(registered[DefaultsKey.monitorNetUsage] as? Bool == true
                         && exported.contains(DefaultsKey.monitorNetUsage),
                         "the data usage block is shown by default and travels in backups")
            suite.expect(registered[DefaultsKey.networkUsageScope] as? String == NetworkUsageScope.all.rawValue
                         && exported.contains(DefaultsKey.networkUsageScope),
                         "the scope starts on All and travels in backups")
        }
    }

    private static func reading(boot: TimeInterval,
                                _ interfaces: [String: (UInt64, UInt64)],
                                wifi: String? = "en0") -> NetworkUsageReading {
        NetworkUsageReading(bootTime: boot,
                            interfaces: interfaces.mapValues { NetworkInterfaceCounter(received: $0.0, sent: $0.1) },
                            wifiInterface: wifi)
    }
}
