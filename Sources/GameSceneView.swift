import SwiftUI
import SceneKit

struct GameSceneView: UIViewRepresentable {
    let gameManager: GameManager

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = gameManager.scene
        scnView.delegate = gameManager
        scnView.isPlaying = true
        scnView.allowsCameraControl = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}
