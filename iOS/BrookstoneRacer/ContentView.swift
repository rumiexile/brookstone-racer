import SwiftUI
import CoreBluetooth

struct HoldButton: View {
    let symbol: String
    let onChange: (Bool) -> Void
    @State private var pressed = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 44, weight: .bold))
            .frame(width: 110, height: 110)
            .background(Circle().fill(pressed ? Color.orange : Color.white.opacity(0.15)))
            .foregroundColor(.white)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !pressed { pressed = true; onChange(true) } }
                .onEnded { _ in pressed = false; onChange(false) })
    }
}

struct ContentView: View {
    @StateObject private var car = CarBLE()
    @State private var gear: Gear = .two

    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.09, blue: 0.12).ignoresSafeArea()
            if car.connected { driveView } else { connectView }
        }
        .preferredColorScheme(.dark)
    }

    private var connectView: some View {
        VStack(spacing: 16) {
            Text("Brookstone Racer").font(.largeTitle.bold())
            Text(car.status).foregroundColor(.secondary)
            Toggle("Tüm cihazları göster", isOn: $car.showAllDevices).frame(maxWidth: 320)
            List(car.devices.filter { car.showAllDevices || car.isCar($0) }, id: \.identifier) { p in
                Button(p.name ?? "İsimsiz") { car.connect(p) }
            }
            .frame(maxWidth: 420, maxHeight: 260)
            Button("Yeniden Tara") { car.scan() }.buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var driveView: some View {
        VStack {
            HStack {
                Text(car.status).font(.footnote).foregroundColor(.green)
                Spacer()
                Picker("Hız", selection: $gear) {
                    ForEach(Gear.allCases) { Text("Hız \($0.label)").tag($0) }
                }
                .pickerStyle(.segmented).frame(width: 240)
                .onChange(of: gear) { car.gear = $0 }
                Button("Bağlantıyı kes") { car.disconnect() }
            }
            Spacer()
            HStack {
                // Sol başparmak: ileri / geri
                VStack(spacing: 24) {
                    HoldButton(symbol: "arrow.up") { car.vertical = $0 ? .forward : (car.vertical == .forward ? .none : car.vertical) }
                    HoldButton(symbol: "arrow.down") { car.vertical = $0 ? .backward : (car.vertical == .backward ? .none : car.vertical) }
                }
                Spacer()
                // Sağ başparmak: sol / sağ
                HStack(spacing: 24) {
                    HoldButton(symbol: "arrow.left") { car.horizontal = $0 ? .left : (car.horizontal == .left ? .none : car.horizontal) }
                    HoldButton(symbol: "arrow.right") { car.horizontal = $0 ? .right : (car.horizontal == .right ? .none : car.horizontal) }
                }
            }
            Spacer()
        }
        .padding(28)
    }
}
