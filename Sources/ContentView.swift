import SwiftUI
import SceneKit

struct ContentView: View {
    @StateObject private var gameManager = GameManager()
    @State private var isPlaying = false

    var body: some View {
        ZStack {
            if isPlaying {
                GameSceneView(gameManager: gameManager).ignoresSafeArea()
                VStack {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("OVERDRIVE | КАРТА: ГВІЗД").font(.headline).foregroundColor(.orange)
                            Text(gameManager.statusText).font(.caption).foregroundColor(.white)
                            Text(gameManager.controllerStatus).font(.caption2).foregroundColor(gameManager.isControllerConnected ? .green : .yellow)
                        }
                        .padding(10).background(Color.black.opacity(0.65)).cornerRadius(10)
                        Spacer()
                        Text("Швидкість: \(Int(gameManager.speedKmh)) км/год")
                            .font(.title3.bold()).foregroundColor(.cyan)
                            .padding(10).background(Color.black.opacity(0.65)).cornerRadius(10)
                    }.padding()
                    Spacer()
                    if !gameManager.isControllerConnected {
                        HStack(spacing: 12) {
                            Button("Вперед") { gameManager.touchThrottle = 1.0 }
                            Button("Стоп") { gameManager.touchThrottle = 0.0; gameManager.touchSteer = 0.0 }
                            Button("Вліво") { gameManager.touchSteer = -1.0 }
                            Button("Вправо") { gameManager.touchSteer = 1.0 }
                            Button("Авто (△)") { gameManager.toggleVehicle() }
                            Button("Удар (□)") { gameManager.punchAction() }
                        }.buttonStyle(.borderedProminent).padding(.bottom, 12)
                    } else {
                        Text("PS4: R2 Газ | L2 Гальмо | Лівий стік Рух | △ Сісти/Вийти | □ Удар")
                            .font(.caption).foregroundColor(.white).padding(8).background(Color.black.opacity(0.6)).cornerRadius(8).padding(.bottom, 8)
                    }
                }
            } else {
                ZStack {
                    LinearGradient(colors: [Color(red: 0.1, green: 0.05, blue: 0.2), Color.orange.opacity(0.85)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                    VStack(spacing: 20) {
                        Text("OVERDRIVE").font(.system(size: 54, weight: .black, design: .rounded)).foregroundColor(.white).shadow(color: .orange, radius: 10)
                        Text("Відкритий світ • Карта: Гвізд • v0.1").font(.headline).foregroundColor(.white.opacity(0.9))
                        Button(action: { gameManager.setupWorld(); isPlaying = true }) {
                            Text("ГРАТИ (КАРТА ГВІЗД)").font(.title2.bold()).foregroundColor(.black)
                                .padding(.horizontal, 40).padding(.vertical, 16).background(Color.cyan).cornerRadius(16)
                        }
                    }
                }
            }
        }
    }
}
