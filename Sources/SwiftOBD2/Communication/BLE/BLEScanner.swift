import Combine
import CoreBluetooth
import Foundation

/// Focused component responsible for BLE device discovery and peripheral management
class BLEPeripheralScanner: ObservableObject {
    private let lock = NSLock()
    private var peripherals: [CBPeripheral] = []
    private var foundPeripheralCompletion: ((Result<CBPeripheral, Error>) -> Void)?

    private let peripheralSubject = PassthroughSubject<CBPeripheral, Never>()

    /// The peripherals discovered so far, in order of discovery.
    var foundPeripherals: [CBPeripheral] {
        lock.sync { peripherals }
    }

    var peripheralPublisher: AnyPublisher<CBPeripheral, Never> {
        peripheralSubject.eraseToAnyPublisher()
    }

    /// The services ELM327 adapters expose their serial port on.
    static let supportedServices = [
        CBUUID(string: "FFE0"),
        CBUUID(string: "FFF0"),
        CBUUID(string: "18F0"), // e.g. VGate iCar Pro
        NordicUART.serviceUUID, // e.g. OpenDIAG (Nordic UART)
    ]

    /// Name tokens that identify OBD adapters when the serial service UUID is not in the ADV packet.
    /// OpenDIAG often omits NUS from advertising; a service-filtered scan then never sees it (#1435).
    static let knownAdapterNameTokens = [
        "opendiag",
        "icar",
        "vgate",
        "vlinker",
        "vlink", // e.g. IOS-Vlink (#1435)
        "obd",
        "elm",
        "obdlink",
    ]

    /// When true, every advertising peripheral is kept (probe “list all”); when false, OBD filter applies.
    var acceptAllDiscoveries = false

    /// Whether a discovery looks like an ELM327-class adapter worth connecting to.
    static func isLikelyOBDAdapter(name: String?, advertisedServiceUUIDs: [CBUUID]) -> Bool {
        let supported = Set(supportedServices)
        if advertisedServiceUUIDs.contains(where: { supported.contains($0) }) {
            return true
        }
        let normalized = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        guard !normalized.isEmpty else { return false }
        return knownAdapterNameTokens.contains { normalized.contains($0) }
    }

    /// Snapshot of the latest advertisement fields for each found peripheral (probe logging).
    private var storedDiscoveryDetails: [UUID: BLEDiscoveryDetail] = [:]

    var discoveryDetails: [UUID: BLEDiscoveryDetail] {
        lock.sync { storedDiscoveryDetails }
    }

    func reset() {
        lock.sync {
            peripherals.removeAll()
            storedDiscoveryDetails.removeAll()
            foundPeripheralCompletion = nil
        }
    }

    func addDiscoveredPeripheral(_ peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        // Filter out peripherals with invalid RSSI
        guard rssi.intValue < 0 else { return }

        let primary = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        let overflow = advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] as? [CBUUID] ?? []
        let advertised = primary + overflow
        let localName = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name
        let acceptAll = lock.sync { acceptAllDiscoveries }
        guard acceptAll || Self.isLikelyOBDAdapter(name: localName, advertisedServiceUUIDs: advertised) else {
            return
        }

        let detail = BLEDiscoveryDetail(
            name: localName,
            rssi: rssi.intValue,
            advertisedServiceUUIDs: advertised
        )

        let (isNew, completion): (Bool, ((Result<CBPeripheral, Error>) -> Void)?) = lock.sync {
            storedDiscoveryDetails[peripheral.identifier] = detail
            let isNew: Bool
            if let index = peripherals.firstIndex(where: { $0.identifier == peripheral.identifier }) {
                peripherals[index] = peripheral
                isNew = false
            } else {
                peripherals.append(peripheral)
                isNew = true
            }
            defer { foundPeripheralCompletion = nil }
            return (isNew, foundPeripheralCompletion)
        }

        if isNew {
            peripheralSubject.send(peripheral)
            obdInfo("Found new peripheral: \(localName ?? "Unnamed") - RSSI: \(rssi)", category: .bluetooth)
        }

        // Complete waiting continuation if exists
        completion?(.success(peripheral))
    }

    func waitForFirstPeripheral(timeout: TimeInterval) async throws -> CBPeripheral {
        try await withTimeout(seconds: timeout, timeoutError: BLEScannerError.scanTimeout, onTimeout: { [weak self] in
            self?.finishWaiting(.failure(BLEScannerError.scanTimeout))
        }, operation: { [self] in
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<CBPeripheral, Error>) in
                // If we already have peripherals, return the first one
                let known: CBPeripheral? = lock.sync {
                    if let first = peripherals.first { return first }
                    foundPeripheralCompletion = { continuation.resume(with: $0) }
                    return nil
                }
                if let known = known {
                    continuation.resume(returning: known)
                }
            }
        })
    }

    private func finishWaiting(_ result: Result<CBPeripheral, Error>) {
        let completion: ((Result<CBPeripheral, Error>) -> Void)? = lock.sync {
            defer { foundPeripheralCompletion = nil }
            return foundPeripheralCompletion
        }
        completion?(result)
    }
}

// MARK: - Error Types

enum BLEScannerError: Error, LocalizedError {
    case centralManagerNotAvailable
    case bluetoothNotPoweredOn
    case scanTimeout
    case peripheralNotFound

    var errorDescription: String? {
        switch self {
        case .centralManagerNotAvailable:
            return "Bluetooth Central Manager is not available"
        case .bluetoothNotPoweredOn:
            return "Bluetooth is not powered on"
        case .scanTimeout:
            return "BLE scanning timed out"
        case .peripheralNotFound:
            return "No compatible BLE peripheral found"
        }
    }
}
