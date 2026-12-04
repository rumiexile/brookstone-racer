import Foundation

/// Brookstone Racer Micro Car BLE protocol (orijinal Android uygulamasından çözüldü).
///
/// Servis:         0000FFE5-0000-1000-8000-00805F9B34FB
/// Yazma karakt.:  0000FFE9-0000-1000-8000-00805F9B34FB
/// Cihaz adı:      "CarCarClubBLE" (yeni) veya "racing_car_ble" (eski)
///
/// Her komut 4 bayttır ve sürüş sırasında ~90 ms'de bir tekrar gönderilir.
/// Düz komut: b0 = 0x10, b1 = hız | yön bitleri. Gönderilmeden önce rastgele
/// bir anahtarla karıştırılır: [e0, e1, e2, key].
enum Vertical { case forward, backward, none }
enum Horizontal { case left, right, none }

enum Gear: UInt8, CaseIterable, Identifiable {
    case one = 0x10, two = 0x20, three = 0x40
    var id: UInt8 { rawValue }
    var label: String {
        switch self { case .one: return "1"; case .two: return "2"; case .three: return "3" }
    }
}

enum CarProtocol {
    static let serviceUUID = "FFE5"
    static let writeCharUUID = "FFE9"
    static let deviceNames = ["CarCarClubBLE", "racing_car_ble"]
    static let sendInterval: TimeInterval = 0.09
    static let stopHoldTime: TimeInterval = 0.2

    static func plainBytes(_ v: Vertical, _ h: Horizontal, _ gear: Gear) -> (UInt8, UInt8) {
        var b1 = gear.rawValue
        switch v { case .forward: b1 |= 0x08; case .backward: b1 |= 0x04; case .none: break }
        switch h { case .left: b1 |= 0x02; case .right: b1 |= 0x01; case .none: break }
        return (0x10, b1)
    }

    static func packet(_ v: Vertical, _ h: Horizontal, _ gear: Gear,
                       key: UInt8 = UInt8.random(in: 0...254)) -> Data {
        let (b0, b1) = plainBytes(v, h, gear)
        let c  = b0 &+ b1 &+ (b0 ^ b1)
        let e2 = (c &+ 0x59 &- key) ^ 0x4C
        let e1 = ((e2 &+ (b1 ^ key)) ^ 0x59) &+ 0x4C
        let e0 = ((e1 &+ (b0 ^ key)) ^ 0x59) &- 0x4C
        return Data([e0, e1, e2, key])
    }
}
