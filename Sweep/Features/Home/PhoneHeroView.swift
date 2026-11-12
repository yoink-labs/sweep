import SceneKit
import SwiftUI
import UIKit

/// A 3D exploded-view plate of the phone: the chassis, its real readout, and
/// cyanotype photographs lifting out of it along thin leader lines. Built from
/// SceneKit primitives, so there is no model file to keep in sync.
struct PhoneHeroView: UIViewRepresentable {
    let storage: StorageSnapshot
    let library: LibrarySummary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeCoordinator() -> PhoneHeroCoordinator {
        PhoneHeroCoordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.cameraNode
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = false
        view.autoenablesDefaultLighting = false
        view.isPlaying = true
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        context.coordinator.attach(to: view)
        context.coordinator.update(storage: storage, library: library)
        context.coordinator.setMotion(enabled: !reduceMotion)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.update(storage: storage, library: library)
        context.coordinator.setMotion(enabled: !reduceMotion)
    }
}

@MainActor
final class PhoneHeroCoordinator: NSObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    private let world = SCNNode()
    private let phone = SCNNode()
    private let screenMaterial = SCNMaterial()
    private let scanLine = SCNNode()
    private var plates: [SCNNode] = []
    private var plateRest: [SCNVector3] = []
    private var lastScreenKey = ""
    private var motionEnabled = true
    private var hasPlayedIntro = false
    private weak var view: SCNView?

    override init() {
        super.init()
        build()
    }

    // MARK: Public

    func attach(to view: SCNView) {
        self.view = view
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        view.addGestureRecognizer(tap)
        playIntroIfNeeded()
    }

    func update(storage: StorageSnapshot, library: LibrarySummary) {
        let key = [
            "\(storage.isAvailable)",
            "\(storage.totalBytes)",
            "\(storage.availableBytes)",
            "\(library.photoCount)",
            "\(library.videoCount)",
            "\(library.access.rawValue)",
        ].joined(separator: "-")
        guard key != lastScreenKey else { return }
        lastScreenKey = key
        screenMaterial.diffuse.contents = HeroArtRenderer.screen(storage: storage, library: library)
        view?.setNeedsDisplay()
    }

    func setMotion(enabled: Bool) {
        guard enabled != motionEnabled else { return }
        motionEnabled = enabled

        if enabled {
            view?.isPlaying = true
            startIdleMotion()
        } else {
            stopIdleMotion()
            phone.eulerAngles = SCNVector3Zero
            for (index, plate) in plates.enumerated() where index < plateRest.count {
                plate.removeAllActions()
                plate.position = plateRest[index]
                plate.opacity = 1
            }
            view?.isPlaying = false
            view?.setNeedsDisplay()
        }
    }

    // MARK: Scene

    private func build() {
        scene.background.contents = UIColor.clear
        scene.rootNode.addChildNode(world)

        buildCamera()
        buildLights()
        buildPhone()
        buildPlates()
    }

    private func buildCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 42
        camera.projectionDirection = .vertical
        camera.wantsHDR = true
        camera.bloomIntensity = 0.26
        camera.bloomThreshold = 0.72
        camera.bloomBlurRadius = 16
        camera.wantsExposureAdaptation = false
        camera.zNear = 0.1
        camera.zFar = 30

        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.01, 2.05)
        scene.rootNode.addChildNode(cameraNode)
    }

    private func buildLights() {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(hex: 0xB8D8E8)
        ambient.intensity = 150
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let key = SCNLight()
        key.type = .directional
        key.color = UIColor(hex: 0xFFE9D0)
        key.intensity = 920
        key.castsShadow = false
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.eulerAngles = SCNVector3(-0.5, 0.6, 0)
        scene.rootNode.addChildNode(keyNode)

        let rim = SCNLight()
        rim.type = .omni
        rim.color = UIColor(hex: 0x9BE8FF)
        rim.intensity = 720
        rim.attenuationStartDistance = 0.4
        rim.attenuationEndDistance = 5
        let rimNode = SCNNode()
        rimNode.light = rim
        rimNode.position = SCNVector3(-0.95, 0.85, -1.0)
        scene.rootNode.addChildNode(rimNode)

        let warm = SCNLight()
        warm.type = .omni
        warm.color = UIColor(hex: 0xFF5C3A)
        warm.intensity = 95
        warm.attenuationStartDistance = 0.5
        warm.attenuationEndDistance = 4
        let warmNode = SCNNode()
        warmNode.light = warm
        warmNode.position = SCNVector3(1.1, -1.0, 0.7)
        scene.rootNode.addChildNode(warmNode)

        let face = SCNLight()
        face.type = .omni
        face.color = UIColor(hex: 0xCFE9FF)
        face.intensity = 120
        face.attenuationStartDistance = 0.2
        face.attenuationEndDistance = 2.2
        let faceNode = SCNNode()
        faceNode.light = face
        faceNode.position = SCNVector3(0, 0.1, 0.7)
        scene.rootNode.addChildNode(faceNode)
    }

    private func buildPhone() {
        phone.position = SCNVector3(0, 0.01, 0)

        let body = SCNBox(width: 0.62, height: 1.26, length: 0.052, chamferRadius: 0.036)
        body.chamferSegmentCount = 10

        let chassis = SCNMaterial()
        chassis.lightingModel = .physicallyBased
        chassis.diffuse.contents = UIColor(hex: 0x0B2233)
        chassis.metalness.contents = 0.58
        chassis.roughness.contents = 0.3
        chassis.clearCoat.contents = 0.7
        chassis.clearCoatRoughness.contents = 0.18

        let back = SCNMaterial()
        back.lightingModel = .physicallyBased
        back.diffuse.contents = UIColor(hex: 0x071827)
        back.metalness.contents = 0.5
        back.roughness.contents = 0.42

        body.materials = [chassis, back, chassis, chassis, chassis, chassis]
        phone.addChildNode(SCNNode(geometry: body))

        let screen = SCNPlane(width: 0.575, height: 1.19)
        screen.cornerRadius = 0.03
        screenMaterial.lightingModel = .constant
        screenMaterial.diffuse.contents = UIColor.black
        screenMaterial.isDoubleSided = false
        screen.materials = [screenMaterial]

        let screenNode = SCNNode(geometry: screen)
        screenNode.position = SCNVector3(0, 0, 0.0265)
        phone.addChildNode(screenNode)

        // A luminous rim, drawn as a texture so it stays crisp at any size.
        let rimPlane = SCNPlane(width: 0.63, height: 1.27)
        let rimMaterial = SCNMaterial()
        rimMaterial.lightingModel = .constant
        rimMaterial.diffuse.contents = HeroArtRenderer.rim()
        rimMaterial.blendMode = .add
        rimMaterial.isDoubleSided = true
        rimMaterial.writesToDepthBuffer = false
        rimPlane.materials = [rimMaterial]
        let rimNode = SCNNode(geometry: rimPlane)
        rimNode.position = SCNVector3(0, 0, 0.029)
        rimNode.renderingOrder = 30
        phone.addChildNode(rimNode)

        buildScanLine()
        world.addChildNode(phone)
    }

    private func buildScanLine() {
        let line = SCNPlane(width: 0.55, height: 0.0022)
        let lineMaterial = SCNMaterial()
        lineMaterial.lightingModel = .constant
        lineMaterial.diffuse.contents = UIColor(hex: 0x9BE8FF)
        lineMaterial.emission.contents = UIColor(hex: 0x9BE8FF, alpha: 0.65)
        lineMaterial.blendMode = .add
        lineMaterial.writesToDepthBuffer = false
        line.materials = [lineMaterial]

        scanLine.addChildNode(SCNNode(geometry: line))
        scanLine.position = SCNVector3(0, -0.40, 0.0305)
        scanLine.renderingOrder = 40

        let glowPlane = SCNPlane(width: 0.6, height: 0.07)
        let glowMaterial = SCNMaterial()
        glowMaterial.lightingModel = .constant
        glowMaterial.diffuse.contents = Self.scanGlowImage()
        glowMaterial.blendMode = .add
        glowMaterial.writesToDepthBuffer = false
        glowPlane.materials = [glowMaterial]
        let glowNode = SCNNode(geometry: glowPlane)
        glowNode.position = SCNVector3(0, 0, -0.0005)
        glowNode.renderingOrder = 39
        scanLine.addChildNode(glowNode)

        phone.addChildNode(scanLine)
    }

    private static func scanGlowImage() -> UIImage {
        let size = CGSize(width: 320, height: 64)
        return UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor(hex: 0x9BE8FF, alpha: 0).cgColor,
                    UIColor(hex: 0x9BE8FF, alpha: 0.16).cgColor,
                    UIColor(hex: 0x9BE8FF, alpha: 0.16).cgColor,
                    UIColor(hex: 0x9BE8FF, alpha: 0).cgColor,
                ] as CFArray,
                locations: [0, 0.4, 0.6, 1]
            )!
            cg.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }
    }

    private func buildPlates() {
        struct Spec {
            let position: SCNVector3
            let rotation: SCNVector3
        }

        let specs: [Spec] = [
            Spec(position: SCNVector3(0.48, 0.40, 0.06), rotation: SCNVector3(0.03, -0.44, 0.02)),
            Spec(position: SCNVector3(-0.50, 0.02, 0.14), rotation: SCNVector3(-0.02, 0.50, -0.03)),
            Spec(position: SCNVector3(0.44, -0.43, 0.22), rotation: SCNVector3(0.02, -0.30, 0.05)),
        ]

        let rodMaterial = SCNMaterial()
        rodMaterial.lightingModel = .constant
        rodMaterial.diffuse.contents = UIColor(hex: 0x9BE8FF, alpha: 0.55)
        rodMaterial.emission.contents = UIColor(hex: 0x9BE8FF, alpha: 0.55)
        rodMaterial.blendMode = .add
        rodMaterial.writesToDepthBuffer = false

        for (index, spec) in specs.enumerated() {
            let plate = SCNPlane(width: 0.30, height: 0.386)
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = HeroArtRenderer.photograph(index: index)
            material.isDoubleSided = true
            plate.materials = [material]

            let node = SCNNode(geometry: plate)
            node.position = spec.position
            node.eulerAngles = spec.rotation
            world.addChildNode(node)
            plates.append(node)
            plateRest.append(spec.position)

            let anchor = SCNVector3(
                spec.position.x > 0 ? 0.30 : -0.30,
                spec.position.y * 0.62,
                0.01
            )
            let target = SCNVector3(spec.position.x, spec.position.y, spec.position.z - 0.01)
            world.addChildNode(Self.leader(from: anchor, to: target, material: rodMaterial))

            let dot = SCNNode(geometry: SCNSphere(radius: 0.006))
            let dotMaterial = SCNMaterial()
            dotMaterial.lightingModel = .constant
            dotMaterial.diffuse.contents = UIColor(hex: 0x9BE8FF)
            dotMaterial.emission.contents = UIColor(hex: 0x9BE8FF, alpha: 0.8)
            dot.geometry?.materials = [dotMaterial]
            dot.position = target
            world.addChildNode(dot)
        }
    }

    private static func leader(from: SCNVector3, to: SCNVector3, material: SCNMaterial) -> SCNNode {
        let dx = to.x - from.x
        let dy = to.y - from.y
        let dz = to.z - from.z
        let length = sqrt(dx * dx + dy * dy + dz * dz)

        let cylinder = SCNCylinder(radius: 0.0018, height: CGFloat(length))
        cylinder.radialSegmentCount = 6
        cylinder.materials = [material]

        let node = SCNNode(geometry: cylinder)
        node.position = SCNVector3(
            (from.x + to.x) / 2,
            (from.y + to.y) / 2,
            (from.z + to.z) / 2
        )
        node.look(
            at: to,
            up: SCNVector3(0, 0, 1),
            localFront: SCNVector3(0, 1, 0)
        )
        return node
    }

    // MARK: Motion

    private func playIntroIfNeeded() {
        guard !hasPlayedIntro else { return }
        hasPlayedIntro = true

        guard motionEnabled else {
            phone.opacity = 1
            for (index, plate) in plates.enumerated() where index < plateRest.count {
                plate.position = plateRest[index]
                plate.opacity = 1
            }
            view?.isPlaying = false
            view?.setNeedsDisplay()
            return
        }

        phone.opacity = 0
        let arrive = SCNAction.fadeIn(duration: 0.7)
        arrive.timingMode = .easeOut
        phone.runAction(arrive)

        for (index, plate) in plates.enumerated() where index < plateRest.count {
            let rest = plateRest[index]
            plate.position = SCNVector3(rest.x * 0.35, rest.y * 0.35, rest.z)
            plate.opacity = 0

            let settle = SCNAction.group([
                .move(to: rest, duration: 1.15),
                .fadeIn(duration: 0.55),
            ])
            settle.timingMode = .easeOut
            plate.runAction(.sequence([.wait(duration: 0.32 + Double(index) * 0.12), settle]))
        }

        startIdleMotion(delay: 1.1)
    }

    private func startIdleMotion(delay: TimeInterval = 0) {
        guard motionEnabled else { return }

        let scanUp = SCNAction.moveBy(x: 0, y: 0.78, z: 0, duration: 3.6)
        scanUp.timingMode = .easeInEaseOut
        let scanDown = SCNAction.moveBy(x: 0, y: -0.78, z: 0, duration: 3.6)
        scanDown.timingMode = .easeInEaseOut
        scanLine.runAction(
            .repeatForever(.sequence([scanUp, scanDown])),
            forKey: "scan"
        )

        let sway = SCNAction.sequence([
            .rotateBy(x: 0, y: 0.05, z: 0, duration: 6),
            .rotateBy(x: 0, y: -0.10, z: 0, duration: 12),
            .rotateBy(x: 0, y: 0.05, z: 0, duration: 6),
        ])
        phone.runAction(.sequence([.wait(duration: delay), .repeatForever(sway)]), forKey: "sway")

        for (index, plate) in plates.enumerated() {
            let duration = 3.0 + Double(index) * 0.55
            let bob = SCNAction.sequence([
                .moveBy(x: 0, y: 0.022, z: 0, duration: duration),
                .moveBy(x: 0, y: -0.022, z: 0, duration: duration),
            ])
            plate.runAction(.sequence([.wait(duration: delay + Double(index) * 0.2), .repeatForever(bob)]), forKey: "bob")

            let turn = SCNAction.sequence([
                .rotateBy(x: 0, y: 0.06, z: 0, duration: duration * 1.4),
                .rotateBy(x: 0, y: -0.12, z: 0, duration: duration * 2.8),
                .rotateBy(x: 0, y: 0.06, z: 0, duration: duration * 1.4),
            ])
            plate.runAction(.sequence([.wait(duration: delay), .repeatForever(turn)]), forKey: "turn")
        }
    }

    private func stopIdleMotion() {
        phone.removeAction(forKey: "sway")
        scanLine.removeAction(forKey: "scan")
        for plate in plates {
            plate.removeAction(forKey: "bob")
            plate.removeAction(forKey: "turn")
        }
    }

    @objc
    private func handleTap() {
        guard motionEnabled else { return }
        SweepHaptics.tap()
        for plate in plates {
            let out = SCNAction.moveBy(x: 0, y: 0.035, z: 0.01, duration: 0.22)
            out.timingMode = .easeOut
            plate.runAction(.sequence([out, out.reversed()]), forKey: "pulse")
        }
    }
}
