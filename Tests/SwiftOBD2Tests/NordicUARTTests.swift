@testable import SwiftOBD2
import CoreBluetooth
import Testing

@Suite("Nordic UART (OpenDIAG) BLE UUIDs")
struct NordicUARTTests {
    @Test("NUS service and characteristic UUIDs match the Nordic UART Service spec")
    func nordicUARTUUIDs() {
        #expect(NordicUART.serviceUUID == CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"))
        #expect(NordicUART.rxCharacteristicUUID == CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"))
        #expect(NordicUART.txCharacteristicUUID == CBUUID(string: "6E400003-B5A3-F393-E0A9-E50E24DCCA9E"))
    }

    @Test("BLE scan includes Nordic UART so OpenDIAG is discoverable")
    func supportedServicesIncludesNordicUART() {
        #expect(BLEPeripheralScanner.supportedServices.contains(NordicUART.serviceUUID))
    }

    @Test("Known-peripheral connect budget covers OpenDIAG first-bond pairing")
    func knownPeripheralConnectTimeoutCoversOpenDIAGBond() {
        // OpenDIAG requires Just Works bonding (encrypted NUS) and may show an iOS pair sheet.
        // connectToPeripheral used a 5s budget and timed out after discovery (#1435).
        #expect(BLEConstants.knownPeripheralConnectionTimeout >= 30)
    }
}
