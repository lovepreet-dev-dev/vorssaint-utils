// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import CoreLocation
import CoreWLAN
import Darwin
import Foundation
import Network

/// Keeps the data usage ledger up to date in the background while the
/// Network feature is installed, and publishes it for the panel.
///
/// Reading the counters is one sysctl, so a reading a minute costs nothing
/// noticeable. Extra readings happen when the connection changes, before
/// sleep and before quitting, so bytes land on the right network and the
/// stored baseline is fresh.
final class NetworkUsageTracker: ObservableObject {
    static let shared = NetworkUsageTracker()

    /// Main-thread copies for the views.
    @Published private(set) var ledger: NetworkUsageLedger?
    @Published private(set) var wifi = WiFiState.unknown

    enum WiFiState: Equatable {
        case unknown
        /// No Wi-Fi hardware, Wi-Fi off, or not joined to a network.
        case notConnected
        /// Joined, but macOS hides the name until Location access is granted.
        case nameHidden
        case connected(String)
    }

    private static let readingInterval: TimeInterval = 60
    /// Writing after every reading would wake the disk for nothing: what moved
    /// between saves is recovered from the stored baseline on the next launch.
    private static let saveInterval: TimeInterval = 300

    private let queue = DispatchQueue(label: "com.vorssaint.utils.network-usage", qos: .utility)
    private let store: NetworkUsageStore
    // Touched only on `queue`.
    private var working: NetworkUsageLedger?
    private var timer: DispatchSourceTimer?
    private var pathMonitor: NWPathMonitor?
    private var lastSave = Date.distantPast
    private var isRunning = false
    // Touched only on the main thread.
    private var observers: [NSObjectProtocol] = []

    init(store: NetworkUsageStore = NetworkUsageStore(fileURL: NetworkUsageTracker.defaultFileURL)) {
        self.store = store
    }

    static var defaultFileURL: URL {
        let container = PrivateFileStore.containerURL
            ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("com.vorssaint.utils")
        return container.appendingPathComponent("NetworkUsage.json")
    }

    // MARK: - Lifecycle

    // Touched only on the main thread.
    private var preferencesObserver: NSObjectProtocol?

    /// Tracks while the Network feature is installed and its data usage block
    /// is shown; hiding the block or uninstalling the feature stops all work.
    /// Safe to call repeatedly.
    func syncWithPreferences() {
        dispatchPrecondition(condition: .onQueue(.main))
        if preferencesObserver == nil {
            preferencesObserver = NotificationCenter.default.addObserver(
                forName: UserDefaults.didChangeNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.applyPreferences()
            }
        }
        applyPreferences()
    }

    private func applyPreferences() {
        let wanted = AppFeature.monitorNetwork.isAvailable
            && UserDefaults.standard.bool(forKey: DefaultsKey.monitorNetUsage)
        if wanted { start() } else { stop() }
    }

    private func start() {
        guard observers.isEmpty else { return }
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.willSleepNotification,
                                            object: nil, queue: .main) { [weak self] _ in
            self?.takeReading(forceSave: true)
        })
        observers.append(center.addObserver(forName: NSWorkspace.didWakeNotification,
                                            object: nil, queue: .main) { [weak self] _ in
            self?.takeReading(forceSave: false)
        })
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification,
                                                                object: nil, queue: .main) { [weak self] _ in
            // Waits so the final baseline reaches the disk before the process exits.
            self?.queue.sync { self?.readAndRecord(forceSave: true) }
        })

        queue.async { [weak self] in
            guard let self, !self.isRunning else { return }
            self.isRunning = true
            var ledger = self.store.load() ?? NetworkUsageLedger(since: Date())
            ledger.prepareForRelaunch(currentWiFiName: Self.currentWiFiName())
            self.working = ledger
            self.readAndRecord(forceSave: true)

            let timer = DispatchSource.makeTimerSource(queue: self.queue)
            timer.schedule(deadline: .now() + Self.readingInterval,
                           repeating: Self.readingInterval,
                           leeway: .seconds(10))
            timer.setEventHandler { [weak self] in self?.readAndRecord(forceSave: false) }
            timer.resume()
            self.timer = timer

            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { [weak self] _ in
                // Already on `queue`: the monitor delivers there.
                self?.readAndRecord(forceSave: true)
            }
            monitor.start(queue: self.queue)
            self.pathMonitor = monitor
        }
    }

    private func stop() {
        guard !observers.isEmpty else { return }
        observers.forEach {
            NSWorkspace.shared.notificationCenter.removeObserver($0)
            NotificationCenter.default.removeObserver($0)
        }
        observers.removeAll()
        queue.async { [weak self] in
            guard let self, self.isRunning else { return }
            self.readAndRecord(forceSave: true)
            self.timer?.cancel()
            self.timer = nil
            self.pathMonitor?.cancel()
            self.pathMonitor = nil
            self.working = nil
            self.isRunning = false
        }
    }

    // MARK: - Actions

    /// Reads now, e.g. when the panel opens, so the numbers are current.
    func refresh() {
        takeReading(forceSave: false)
    }

    /// Clears every total and starts counting from now.
    func reset() {
        queue.async { [weak self] in
            guard let self, self.isRunning else { return }
            // Count up to this moment first, so the reset starts from now.
            self.readAndRecord(forceSave: false)
            guard var ledger = self.working else { return }
            ledger.reset(now: Date())
            self.working = ledger
            self.store.save(ledger)
            self.lastSave = Date()
            self.publish(ledger: ledger, wifi: self.wifiStateNow())
        }
    }

    private func takeReading(forceSave: Bool) {
        queue.async { [weak self] in self?.readAndRecord(forceSave: forceSave) }
    }

    // MARK: - Reading (on `queue`)

    private func readAndRecord(forceSave: Bool) {
        guard isRunning, var ledger = working else { return }
        let wifiState = wifiStateNow()
        if let reading = NetworkUsageReader.read() {
            let name: String?
            if case .connected(let joined) = wifiState { name = joined } else { name = nil }
            ledger.record(reading, wifiName: name)
            working = ledger
        }
        let now = Date()
        if forceSave || now.timeIntervalSince(lastSave) >= Self.saveInterval {
            store.save(ledger)
            lastSave = now
        }
        publish(ledger: ledger, wifi: wifiState)
    }

    private func publish(ledger: NetworkUsageLedger, wifi: WiFiState) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.ledger != ledger { self.ledger = ledger }
            if self.wifi != wifi { self.wifi = wifi }
        }
    }

    private func wifiStateNow() -> WiFiState {
        guard let interface = CWWiFiClient.shared().interface(), interface.powerOn() else {
            return .notConnected
        }
        if let name = interface.ssid(), !name.isEmpty {
            return .connected(name)
        }
        // Without Location access macOS returns no name even when joined, so
        // tell "joined but hidden" apart from "not joined" by the link itself.
        return interface.wlanChannel() != nil ? .nameHidden : .notConnected
    }

    private static func currentWiFiName() -> String? {
        guard let name = CWWiFiClient.shared().interface()?.ssid(), !name.isEmpty else { return nil }
        return name
    }
}

/// Reads the kernel's per-interface byte counters and the boot time.
enum NetworkUsageReader {
    static func read() -> NetworkUsageReading? {
        guard let bootTime = bootTime(), let counters = interfaceCounters() else { return nil }
        let wifiInterface = CWWiFiClient.shared().interface()?.interfaceName
        return NetworkUsageReading(bootTime: bootTime, interfaces: counters, wifiInterface: wifiInterface)
    }

    static func bootTime() -> TimeInterval? {
        var bootTime = timeval()
        var size = MemoryLayout<timeval>.stride
        guard sysctlbyname("kern.boottime", &bootTime, &size, nil, 0) == 0, bootTime.tv_sec > 0 else {
            return nil
        }
        return Double(bootTime.tv_sec) + Double(bootTime.tv_usec) / 1_000_000
    }

    /// The same 64-bit routing-socket counters `NetworkSampler` sums, kept
    /// per interface so Wi-Fi can be told apart from the rest.
    static func interfaceCounters() -> [String: NetworkInterfaceCounter]? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard sysctl(&mib, 6, nil, &length, nil, 0) == 0, length > 0 else { return nil }
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&mib, 6, &buffer, &length, nil, 0) == 0 else { return nil }

        var result: [String: NetworkInterfaceCounter] = [:]
        buffer.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            var offset = 0
            let headerSize = MemoryLayout<if_msghdr>.size
            while offset + headerSize <= length {
                let header = base.advanced(by: offset).assumingMemoryBound(to: if_msghdr.self).pointee
                let messageLength = Int(header.ifm_msglen)
                guard messageLength > 0, offset + messageLength <= length else { break }
                if Int32(header.ifm_type) == RTM_IFINFO2,
                   offset + MemoryLayout<if_msghdr2>.size <= length {
                    let info = base.advanced(by: offset).assumingMemoryBound(to: if_msghdr2.self).pointee
                    var nameBuffer = [CChar](repeating: 0, count: Int(IFNAMSIZ))
                    if if_indextoname(UInt32(info.ifm_index), &nameBuffer) != nil {
                        let name = String(cString: nameBuffer)
                        if MetricFormat.includeNetworkInterface(name) {
                            result[name] = NetworkInterfaceCounter(received: info.ifm_data.ifi_ibytes,
                                                                   sent: info.ifm_data.ifi_obytes)
                        }
                    }
                }
                offset += messageLength
            }
        }
        return result
    }
}

/// Asks for Location access, which macOS requires before it reveals the
/// name of the joined Wi-Fi network. Only asked when the person chooses
/// the Wi-Fi view and taps the button; nothing else uses location.
final class NetworkUsageLocationAccess: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = NetworkUsageLocationAccess()

    @Published private(set) var status: CLAuthorizationStatus
    private let manager = CLLocationManager()

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
    }

    var canAsk: Bool { status == .notDetermined }
    var isDenied: Bool { status == .denied || status == .restricted }

    func request() {
        manager.requestWhenInUseAuthorization()
    }

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
            NSWorkspace.shared.open(url)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            self.status = status
            NetworkUsageTracker.shared.refresh()
        }
    }
}
