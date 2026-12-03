import CoreBluetooth
import Foundation

/// Nordic UART Service (NUS) UUIDs used by OpenDIAG and similar ELM327 adapters.
///
/// - Service: `6E400001-…`
/// - RX (central → peripheral write): `6E400002-…`
/// - TX (peripheral → central notify): `6E400003-…`
enum NordicUART {
    static let serviceUUID = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    static let rxCharacteristicUUID = CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E")
    static let txCharacteristicUUID = CBUUID(string: "6E400003-B5A3-F393-E0A9-E50E24DCCA9E")
}
