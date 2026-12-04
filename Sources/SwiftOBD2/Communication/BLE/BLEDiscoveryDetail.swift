import CoreBluetooth
import Foundation

/// Advertisement snapshot for a peripheral seen during a BLE scan (#1435 probe logging).
public struct BLEDiscoveryDetail: Sendable, Equatable {
    public let name: String?
    public let rssi: Int
    public let advertisedServiceUUIDs: [CBUUID]

    public init(name: String?, rssi: Int, advertisedServiceUUIDs: [CBUUID]) {
        self.name = name
        self.rssi = rssi
        self.advertisedServiceUUIDs = advertisedServiceUUIDs
    }

    /// Compact service list for probe transcripts.
    public var advertisedServicesDescription: String {
        guard !advertisedServiceUUIDs.isEmpty else { return "none" }
        return advertisedServiceUUIDs.map(\.uuidString).joined(separator: ",")
    }
}
