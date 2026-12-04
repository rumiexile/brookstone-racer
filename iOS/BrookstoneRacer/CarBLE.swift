import Foundation
import CoreBluetooth

final class CarBLE: NSObject, ObservableObject {
    @Published var status = "Bluetooth bekleniyor…"
    @Published var devices: [CBPeripheral] = []
    @Published var connected = false
    @Published var showAllDevices = false

    var vertical: Vertical = .none { didSet { driveChanged() } }
    var horizontal: Horizontal = .none { didSet { driveChanged() } }
    var gear: Gear = .two

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var timer: Timer?
    private var stopUntil: Date?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func isCar(_ p: CBPeripheral) -> Bool {
        guard let n = p.name else { return false }
        return CarProtocol.deviceNames.contains { n.localizedCaseInsensitiveContains($0) }
    }

    func scan() {
        guard central.state == .poweredOn else { return }
        devices.removeAll()
        status = "Araba aranıyor…"
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    func connect(_ p: CBPeripheral) {
        central.stopScan()
        peripheral = p
        p.delegate = self
        status = "Bağlanıyor: \(p.name ?? "?")"
        central.connect(p)
    }

    func disconnect() {
        if let p = peripheral { central.cancelPeripheralConnection(p) }
    }

    // MARK: Sürüş döngüsü (orijinal uygulama gibi 90 ms'de bir gönderir)
    private func driveChanged() {
        guard writeChar != nil else { return }
        if vertical == .none && horizontal == .none {
            stopUntil = Date().addingTimeInterval(CarProtocol.stopHoldTime)
        } else {
            stopUntil = nil
        }
        sendNow()
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: CarProtocol.sendInterval, repeats: true) { [weak self] _ in
                self?.tick()
            }
        }
    }

    private func tick() {
        if let until = stopUntil, Date() > until {
            timer?.invalidate(); timer = nil; stopUntil = nil
            return
        }
        sendNow()
    }

    private func sendNow() {
        guard let p = peripheral, let c = writeChar else { return }
        let data = CarProtocol.packet(vertical, horizontal, gear)
        let type: CBCharacteristicWriteType =
            c.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse
        p.writeValue(data, for: c, type: type)
    }
}

extension CarBLE: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: scan()
        case .unauthorized: status = "Bluetooth izni verilmedi (Ayarlar > Gizlilik)"
        case .poweredOff: status = "Bluetooth kapalı"
        default: status = "Bluetooth kullanılamıyor"
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover p: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard p.name != nil, !devices.contains(where: { $0.identifier == p.identifier }) else { return }
        devices.append(p)
        // Bilinen isimli tek araba bulunursa otomatik bağlan
        if isCar(p) && peripheral == nil { connect(p) }
    }

    func centralManager(_ central: CBCentralManager, didConnect p: CBPeripheral) {
        status = "Servisler aranıyor…"
        p.discoverServices([CBUUID(string: CarProtocol.serviceUUID)])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        status = "Bağlantı başarısız"; peripheral = nil
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        connected = false; writeChar = nil; peripheral = nil
        timer?.invalidate(); timer = nil
        status = "Bağlantı koptu"
        scan()
    }
}

extension CarBLE: CBPeripheralDelegate {
    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        guard let s = p.services?.first(where: { $0.uuid == CBUUID(string: CarProtocol.serviceUUID) }) else {
            status = "FFE5 servisi bulunamadı"; return
        }
        p.discoverCharacteristics([CBUUID(string: CarProtocol.writeCharUUID)], for: s)
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        guard let c = s.characteristics?.first(where: { $0.uuid == CBUUID(string: CarProtocol.writeCharUUID) }) else {
            status = "FFE9 karakteristiği bulunamadı"; return
        }
        writeChar = c
        connected = true
        status = "Bağlandı: \(p.name ?? "araba")"
    }
}
