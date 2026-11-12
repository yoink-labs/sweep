import SceneKit
import SwiftUI
import UIKit

/// A 3D exploded-view plate of the phone the app is running on: the chassis,
/// its real readout, and cyanotype photographs lifting out of it along thin
/// leader lines. The body shape, cutout and hinge come from `DeviceProfile`.
struct PhoneHeroView: UIViewRepresentable {
    let storage: StorageSnapshot
    let library: LibrarySummary
    let profile: DeviceProfile

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeCoordinator() -> PhoneHeroCoordinator {
        PhoneHeroCoordinator(profile: profile)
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

    private let profile: DeviceProfile
    private let bodyWidth: CGFloat
    private let bodyHeight: CGFloat
    private let screenWidth: CGFloat
    private let screenHeight: CGFloat

    private let world = SCNNode()
    private let phone = SCNNode()
    private let screenMaterial = SCNMaterial()
    private var plates: [SCNNode] = []
    private var plateRest: [SCNVector3] = []
    private var lastScreenKey = ""
    private var motionEnabled = true
    private var hasPlayedIntro = false
    private weak var view: SCNView?

    init(profile: DeviceProfile) {
        self.profile = profile

        let scale = profile.modelScale
        let width = 0.62 * scale
        let height = min(0.62 * profile.portraitAspect, 1.26) * scale

        self.bodyWidth = width
        self.bodyHeight = height
        self.screenWidth = width - 0.045
        self.screenHeight = height - 0.07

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

        let textureAspect = screenHeight / screenWidth
        screenMaterial.diffuse.contents = HeroArtRenderer.screen(
            storage: storage,
            size: CGSize(width: 560, height: 560 * textureAspect),
            cutout: profile.cutout,
            showsHinge: profile.isOpen
        )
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

        let body = SCNBox(
            width: bodyWidth,
            height: bodyHeight,
            length: 0.052,
            chamferRadius: bodyWidth * 0.09
        )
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

        let screen = SCNPlane(width: screenWidth, height: screenHeight)
        screen.cornerRadius = min(screenWidth, screenHeight) * 0.05
        screenMaterial.lightingModel = .constant
        screenMaterial.diffuse.contents = UIColor.black
        screenMaterial.isDoubleSided = false
        screen.materials = [screenMaterial]

        let screenNode = SCNNode(geometry: screen)
        screenNode.position = SCNVector3(0, 0, 0.0265)
        phone.addChildNode(screenNode)

        // A luminous rim, drawn as a texture so it stays crisp at any size.
        let rimPlaneWidth = bodyWidth + 0.008
        let rimPlaneHeight = bodyHeight + 0.008
        let rimPlane = SCNPlane(width: rimPlaneWidth, height: rimPlaneHeight)
        let rimMaterial = SCNMaterial()
        rimMaterial.lightingModel = .constant
        rimMaterial.diffuse.contents = HeroArtRenderer.rim(
            size: CGSize(
                width: 620,
                height: 620 * (rimPlaneHeight / rimPlaneWidth)
            ),
            corner: 620 * 0.089,
            showsHinge: profile.isOpen
        )
        rimMaterial.blendMode = .add
        rimMaterial.isDoubleSided = true
        rimMaterial.writesToDepthBuffer = false
        rimPlane.materials = [rimMaterial]
        let rimNode = SCNNode(geometry: rimPlane)
        rimNode.position = SCNVector3(0, 0, 0.029)
        rimNode.renderingOrder = 30
        phone.addChildNode(rimNode)

        world.addChildNode(phone)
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

        let xScale = Float(bodyWidth / 0.62)
        let yScale = Float(bodyHeight / 1.26)
        let plateScale: CGFloat = profile.isFoldable ? 0.88 : 1

        let rodMaterial = SCNMaterial()
        rodMaterial.lightingModel = .constant
        rodMaterial.diffuse.contents = UIColor(hex: 0x9BE8FF, alpha: 0.55)
        rodMaterial.emission.contents = UIColor(hex: 0x9BE8FF, alpha: 0.55)
        rodMaterial.blendMode = .add
        rodMaterial.writesToDepthBuffer = false

        for (index, spec) in specs.enumerated() {
            let plate = SCNPlane(width: 0.30 * plateScale, height: 0.386 * plateScale)
            let material = SCNMaterial()
            material.lightingModel = .constant
            material.diffuse.contents = HeroArtRenderer.photograph(index: index)
            material.isDoubleSided = true
            plate.materials = [material]

            let position = SCNVector3(
                spec.position.x * xScale,
                spec.position.y * yScale,
                spec.position.z
            )

            let node = SCNNode(geometry: plate)
            node.position = position
            node.eulerAngles = spec.rotation
            world.addChildNode(node)
            plates.append(node)
            plateRest.append(position)

            let anchor = SCNVector3(
                position.x > 0 ? Float(bodyWidth / 2) : Float(-bodyWidth / 2),
                position.y * 0.62,
                0.01
            )
            let target = SCNVector3(position.x, position.y, position.z - 0.01)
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
