import Foundation
import SceneKit
import GameController
import Combine

class GameManager: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene(), cameraNode = SCNNode()
    @Published var statusText = "Пішки (△ Сісти | □ Удар)"
    @Published var controllerStatus = "Підключи PS4 по Bluetooth"
    @Published var isControllerConnected = false
    @Published var speedKmh: Float = 0
    var playerNode = SCNNode(), activeCarNode: SCNNode?, isInCar = false, speed: Float = 0, heading: Float = 0
    var cars: [(n: SCNNode, v: Float, d: Float, st: Bool)] = [], npcs: [(n: SCNNode, d: Float, ko: Float)] = []
    var touchThrottle: Float = 0, touchSteer: Float = 0, lastT: TimeInterval = 0

    override init() {
        super.init()
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in self?.pad() }
        pad()
    }
    func pad() {
        if let gp = GCController.controllers().first {
            isControllerConnected = true; controllerStatus = "PS4 підключено"
            gp.extendedGamepad?.buttonY.pressedChangedHandler = { [weak self] _, _, p in if p { self?.toggleVehicle() } }
            gp.extendedGamepad?.buttonX.pressedChangedHandler = { [weak self] _, _, p in if p { self?.punchAction() } }
        }
    }
    func setupWorld() {
        scene.rootNode.childNodes.forEach { $0.removeFromParentNode() }; cars.removeAll(); npcs.removeAll()
        scene.background.contents = UIColor(red: 0.95, green: 0.55, blue: 0.25, alpha: 1)
        let sun = SCNNode(); sun.light = SCNLight(); sun.light?.type = .directional; sun.eulerAngles = SCNVector3(-0.8, 0.8, 0); scene.rootNode.addChildNode(sun)
        let g = SCNNode(geometry: SCNBox(width: 600, height: 1, length: 600, chamferRadius: 0)); g.geometry?.firstMaterial?.diffuse.contents = UIColor.darkGray; g.position.y = -0.5; scene.rootNode.addChildNode(g)
        for i in stride(from: -200, through: 200, by: 100) {
            let rz = SCNNode(geometry: SCNBox(width: 22, height: 0.05, length: 600, chamferRadius: 0)); rz.geometry?.firstMaterial?.diffuse.contents = UIColor.black; rz.position = SCNVector3(Float(i), 0.02, 0); scene.rootNode.addChildNode(rz)
            let rx = SCNNode(geometry: SCNBox(width: 600, height: 0.05, length: 22, chamferRadius: 0)); rx.geometry?.firstMaterial?.diffuse.contents = UIColor.black; rx.position = SCNVector3(0, 0.03, Float(i)); scene.rootNode.addChildNode(rx)
        }
        for bx in stride(from: -165, through: 165, by: 100) {
            for bz in stride(from: -165, through: 165, by: 100) {
                let h = Float.random(in: 20...50); let b = SCNNode(geometry: SCNBox(width: 45, height: CGFloat(h), length: 45, chamferRadius: 1)); b.geometry?.firstMaterial?.diffuse.contents = UIColor.gray; b.position = SCNVector3(Float(bx), h/2, Float(bz)); scene.rootNode.addChildNode(b)
            }
        }
        let pm = SCNNode(geometry: SCNCapsule(capRadius: 0.35, height: 1.8)); pm.geometry?.firstMaterial?.diffuse.contents = UIColor.systemBlue; pm.position.y = 0.9; playerNode.addChildNode(pm); playerNode.position = SCNVector3(0, 0, 10); scene.rootNode.addChildNode(playerNode)
        let hero = carNode(.cyan); hero.position = SCNVector3(4, 0, 10); scene.rootNode.addChildNode(hero); activeCarNode = hero
        for i in 0..<10 {
            let c = carNode([.yellow, .white, .red, .orange][i%4]); let d: Float = i%2==0 ? 1 : -1; c.position = SCNVector3(d < 0 ? 4.5 : -4.5, 0, Float(-200 + i*45)); scene.rootNode.addChildNode(c); cars.append((c, 15, d, false))
        }
        for i in 0..<14 {
            let n = SCNNode(geometry: SCNCapsule(capRadius: 0.32, height: 1.75)); n.geometry?.firstMaterial?.diffuse.contents = UIColor.green; n.position = SCNVector3(i%2==0 ? -13.5 : 13.5, 0.88, Float(-160 + i*25)); scene.rootNode.addChildNode(n); npcs.append((n, i%2==0 ? 1 : -1, 0))
        }
        cameraNode.camera = SCNCamera(); cameraNode.camera?.zFar = 500; scene.rootNode.addChildNode(cameraNode)
    }
    func carNode(_ col: UIColor) -> SCNNode {
        let r = SCNNode(); let b = SCNNode(geometry: SCNBox(width: 2.2, height: 0.9, length: 4.6, chamferRadius: 0.2)); b.geometry?.firstMaterial?.diffuse.contents = col; b.position.y = 0.65; r.addChildNode(b); return r
    }
    func toggleVehicle() {
        DispatchQueue.main.async {
            if self.isInCar, let c = self.activeCarNode { self.isInCar = false; self.playerNode.isHidden = false; self.playerNode.position = SCNVector3(c.position.x - 2.5, 0, c.position.z); self.statusText = "Пішки" }
            else {
                var best = self.activeCarNode
                for i in 0..<self.cars.count where hypot(self.cars[i].n.position.x - self.playerNode.position.x, self.cars[i].n.position.z - self.playerNode.position.z) < 7 { best = self.cars[i].n; self.cars[i].st = true }
                if let t = best, hypot(t.position.x - self.playerNode.position.x, t.position.z - self.playerNode.position.z) < 7 { self.activeCarNode = t; self.heading = t.eulerAngles.y; self.speed = 0; self.isInCar = true; self.playerNode.isHidden = true; self.statusText = "За кермом" }
            }
        }
    }
    func punchAction() {
        guard !isInCar else { return }
        for i in 0..<npcs.count where hypot(npcs[i].n.position.x - playerNode.position.x, npcs[i].n.position.z - playerNode.position.z) < 3.5 { npcs[i].ko = 5; npcs[i].n.eulerAngles.x = .pi/2; npcs[i].n.position.y = 0.3 }
    }
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt = Float(min(lastT == 0 ? 0.016 : time - lastT, 0.05)); lastT = time
        var thr = touchThrottle, brk: Float = 0, stX = touchSteer, wY = touchThrottle
        if let gp = GCController.controllers().first?.extendedGamepad { thr = gp.rightTrigger.value; brk = gp.leftTrigger.value; stX = gp.leftThumbstick.xAxis.value; wY = gp.leftThumbstick.yAxis.value }
        if isInCar, let c = activeCarNode {
            speed = max(-18, min(65, (speed + (thr - brk) * 38 * dt) * 0.985)); if abs(speed) > 0.5 { heading += stX * 2.2 * (speed >= 0 ? -1 : 1) * dt }
            c.eulerAngles.y = heading; c.position.x += sin(heading) * speed * dt; c.position.z += cos(heading) * speed * dt; playerNode.position = c.position
            DispatchQueue.main.async { self.speedKmh = abs(self.speed) * 3.6 }
            cameraNode.position = SCNVector3(c.position.x - sin(heading)*8.5, 3.4, c.position.z - cos(heading)*8.5); cameraNode.look(at: SCNVector3(c.position.x, 1.3, c.position.z))
        } else {
            if abs(stX) > 0.1 || abs(wY) > 0.1 { playerNode.position.x += stX * 7.5 * dt; playerNode.position.z -= wY * 7.5 * dt; playerNode.eulerAngles.y = atan2(stX, -wY) }
            cameraNode.position = SCNVector3(playerNode.position.x, 4.5, playerNode.position.z + 7.5); cameraNode.look(at: SCNVector3(playerNode.position.x, 1.4, playerNode.position.z))
        }
        for i in 0..<cars.count where !cars[i].st { cars[i].n.position.z += cars[i].v * cars[i].d * dt; if abs(cars[i].n.position.z) > 250 { cars[i].n.position.z *= -0.95 } }
        for i in 0..<npcs.count { if npcs[i].ko > 0 { npcs[i].ko -= dt; if npcs[i].ko <= 0 { npcs[i].n.eulerAngles.x = 0; npcs[i].n.position.y = 0.88 } } else { npcs[i].n.position.z += 2 * npcs[i].d * dt; if abs(npcs[i].n.position.z) > 220 { npcs[i].d *= -1 } } }
    }
}
