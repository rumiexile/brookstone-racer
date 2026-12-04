# Brookstone Racer Micro Car – iPhone kumandası

Orijinal Android uygulamasından (com.ihunuo.game.qihuanCar, cocos2d-x) çözülen BLE protokolü:

| | |
|---|---|
| Cihaz adı | `CarCarClubBLE` (yeni) veya `racing_car_ble` (eski) |
| Servis | `0000FFE5-0000-1000-8000-00805F9B34FB` |
| Yazma karakteristiği | `0000FFE9-0000-1000-8000-00805F9B34FB` |
| Paket | 4 bayt, sürerken 90 ms'de bir; bırakınca 200 ms boyunca "dur" paketi |

Düz komut `b0 = 0x10`, `b1 = hız | yön`:
- Yön: ileri `0x08`, geri `0x04`, sol `0x02`, sağ `0x01`
- Hız: `0x10`, `0x20` (varsayılan), `0x40`

Karıştırma (key = 0–254 arası rastgele):
```
c  = b0 + b1 + (b0 ^ b1)
e2 = (c + 0x59 - key) ^ 0x4C
e1 = ((e2 + (b1 ^ key)) ^ 0x59) + 0x4C
e0 = ((e1 + (b0 ^ key)) ^ 0x59) - 0x4C
gönder: [e0, e1, e2, key]        (tümü 8 bit)
```

## 1) Web sürümü – Mac gerekmez (`web/index.html`)
iPhone Safari Web Bluetooth desteklemez; App Store'dan ücretsiz **Bluefy** tarayıcısını kurun.
Dosyayı bir HTTPS adreste yayınlayın (ör. GitHub Pages) ve Bluefy'da açın → "Arabaya Bağlan".

## 2) Yerel iOS uygulaması – Mac + Xcode gerekir (`iOS/`)
```
cd iOS
brew install xcodegen
xcodegen
open BrookstoneRacer.xcodeproj
```
Xcode'da Signing bölümünden Apple ID'nizi seçip iPhone'a çalıştırın (ücretsiz hesapla 7 gün geçerli).
XcodeGen istemezseniz: Xcode > New Project > iOS App (SwiftUI) oluşturup `BrookstoneRacer/` içindeki
4 Swift dosyasını ekleyin ve Info'ya `NSBluetoothAlwaysUsageDescription` anahtarını yazın.
