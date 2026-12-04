@testable import SwiftOBD2
import CoreBluetooth
import Testing

@Suite("BLE peripheral OBD filter (#1435)")
struct BLEPeripheralScannerFilterTests {
    @Test("Accepts peripherals advertising a supported serial service UUID")
    func acceptsAdvertisedSupportedService() {
        #expect(
            BLEPeripheralScanner.isLikelyOBDAdapter(
                name: nil,
                advertisedServiceUUIDs: [CBUUID(string: "18F0")]
            )
        )
        #expect(
            BLEPeripheralScanner.isLikelyOBDAdapter(
                name: "something",
                advertisedServiceUUIDs: [NordicUART.serviceUUID]
            )
        )
    }

    @Test("Accepts OpenDIAG by name when NUS is absent from the advertisement")
    func acceptsOpenDIAGByNameWithoutNUS() {
        #expect(
            BLEPeripheralScanner.isLikelyOBDAdapter(
                name: "OpenDIAG",
                advertisedServiceUUIDs: []
            )
        )
        #expect(
            BLEPeripheralScanner.isLikelyOBDAdapter(
                name: "opendiag-ble",
                advertisedServiceUUIDs: []
            )
        )
    }

    @Test("Accepts common ELM/iCar names without a service UUID in the advertisement")
    func acceptsKnownAdapterNames() {
        for name in ["Vgate iCar Pro", "OBDII", "ELM327", "vLinker FS", "IOS-Vlink"] {
            #expect(
                BLEPeripheralScanner.isLikelyOBDAdapter(name: name, advertisedServiceUUIDs: []),
                "expected \(name) to look like an OBD adapter"
            )
        }
    }

    @Test("Rejects unnamed peripherals with no supported service in the advertisement")
    func rejectsUnrelatedPeripherals() {
        #expect(
            !BLEPeripheralScanner.isLikelyOBDAdapter(
                name: nil,
                advertisedServiceUUIDs: []
            )
        )
        #expect(
            !BLEPeripheralScanner.isLikelyOBDAdapter(
                name: "AirPods Pro",
                advertisedServiceUUIDs: [CBUUID(string: "180A")]
            )
        )
    }
}
