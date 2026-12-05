import Foundation
import CoreBluetooth

/// Cầu nối BLE HID (ESP32-S3 / mạch HID không dây) để tiêm thao tác chuột & chạm vào iOS không cần jailbreak
final class HidBleBridge: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    @Published private(set) var isScanning = false
    @Published private(set) var isConnected = false
    @Published private(set) var connectedDeviceName: String = "Chưa kết nối"
    @Published private(set) var bluetoothStateText: String = "Đang khởi tạo..."

    private var centralManager: CBCentralManager!
    private var targetPeripheral: CBPeripheral?
    private var hidWriteCharacteristic: CBCharacteristic?

    // Service & Characteristic UUID chuẩn của mạch KirKingDom ESP32-S3 HID Bridge
    private let serviceUUID = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    private let rxCharUUID  = CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E")

    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: .main)
    }

    func startScan() {
        guard centralManager.state == .poweredOn else { return }
        isScanning = true
        centralManager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        DispatchQueue.main.asyncAfter(deadline: .now() + 8.0) { [weak self] in
            self?.stopScan()
        }
    }

    func stopScan() {
        if isScanning {
            centralManager.stopScan()
            isScanning = false
        }
    }

    func disconnect() {
        stopScan()
        if let p = targetPeripheral {
            centralManager.cancelPeripheralConnection(p)
        }
        targetPeripheral = nil
        hidWriteCharacteristic = nil
        isConnected = false
        connectedDeviceName = "Chưa kết nối"
    }

    func forwardTouch(_ event: RemoteTouchEvent) {
        guard isConnected, let p = targetPeripheral, let ch = hidWriteCharacteristic else { return }
        var packet = Data(capacity: 11)
        packet.append(KirPacketType.touch.rawValue)
        packet.append(event.action.rawValue)
        packet.append(event.fingerId)
        var x = Float(event.normX).bitPattern.littleEndian
        var y = Float(event.normY).bitPattern.littleEndian
        packet.append(Data(bytes: &x, count: 4))
        packet.append(Data(bytes: &y, count: 4))

        let writeType: CBCharacteristicWriteType = ch.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        p.writeValue(packet, for: ch, type: writeType)
    }

    // MARK: - CBCentralManagerDelegate
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            bluetoothStateText = "Bluetooth sẵn sàng"
        case .poweredOff:
            bluetoothStateText = "Bluetooth đang tắt"
            isConnected = false
        case .unauthorized:
            bluetoothStateText = "Chưa cấp quyền Bluetooth"
        default:
            bluetoothStateText = "Bluetooth không khả dụng"
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        let name = (peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? "").lowercased()
        if name.contains("kirkingdom") || name.contains("esp32") || name.contains("hid") {
            stopScan()
            targetPeripheral = peripheral
            peripheral.delegate = self
            centralManager.connect(peripheral, options: nil)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        connectedDeviceName = peripheral.name ?? "KirKingDom HID"
        peripheral.discoverServices([serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        connectedDeviceName = "Chưa kết nối"
        hidWriteCharacteristic = nil
    }

    // MARK: - CBPeripheralDelegate
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for svc in services where svc.uuid == serviceUUID {
            peripheral.discoverCharacteristics([rxCharUUID], for: svc)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for ch in chars where ch.uuid == rxCharUUID {
            hidWriteCharacteristic = ch
        }
    }
}
