//
//  GameScene.swift
//  TrafficDodge
//
//  THE GAME WORLD, built with SpriteKit (Apple's 2D game framework).
//
//  Key ideas you will learn here:
//  - The game loop: `update(_:)` is called ~60 times per second.
//    Each frame, we move things by  speed × time elapsed  (so the game runs
//    at the same speed on a 60 Hz or a 120 Hz screen).
//  - Nodes: everything on screen is an SKNode, organised in a tree.
//  - Physics contacts: SpriteKit tells us when two hitboxes touch.
//  - Actions: small animations (move, rotate, fade) that SpriteKit runs for us.
//
//  Coordinates: in SpriteKit, (0, 0) is the BOTTOM-left corner and y goes UP.
//  The player drives "up" the screen, so the road and the traffic move DOWN.
//

import SpriteKit
import UIKit

final class GameScene: SKScene, SKPhysicsContactDelegate {

    /// Shared with SwiftUI (score, phase). `weak` avoids a retain cycle.
    weak var gameState: GameState?

    // MARK: - Tuning (play with these numbers!)

    private let laneCount = 3
    private let startSpeed: CGFloat = 380        // points per second
    private let maxSpeed: CGFloat = 950
    private let speedGainPerSecond: CGFloat = 10 // the game gets faster
    private let trafficSpeedRatio: CGFloat = 0.65 // traffic drives forward too, but slower than you
    private let startSpawnInterval: TimeInterval = 1.25
    private let minSpawnInterval: TimeInterval = 0.55

    // MARK: - State

    private var roadSpeed: CGFloat = 0
    private var elapsed: TimeInterval = 0        // seconds since the start of the game
    private var lastUpdateTime: TimeInterval = 0
    private var timeSinceSpawn: TimeInterval = 0
    private var currentLane = 1
    private var isCrashing = false
    private var isBuilt = false

    // MARK: - Nodes & layout

    /// Everything that should shake during a crash lives in `world`.
    private let world = SKNode()
    private var player = SKNode()
    private var laneCenters: [CGFloat] = []
    private var carSize = CGSize.zero
    private var roadMarkings: [SKNode] = []
    private var roadMarkingsCycle: CGFloat = 0
    private var bushes: [SKNode] = []
    private var bushesCycle: CGFloat = 0

    // MARK: - Setup

    /// Called when the scene appears on screen. We build the world once.
    override func didMove(to view: SKView) {
        guard !isBuilt else { return }
        isBuilt = true

        backgroundColor = SKColor(red: 0.20, green: 0.55, blue: 0.25, alpha: 1) // grass
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self
        roadSpeed = startSpeed

        addChild(world)
        buildRoad()
        buildPlayer()
    }

    private func buildRoad() {
        let roadWidth = min(size.width * 0.84, 420)
        let roadLeft = (size.width - roadWidth) / 2
        let laneWidth = roadWidth / CGFloat(laneCount)

        // Asphalt.
        let road = SKShapeNode(rect: CGRect(x: roadLeft, y: -20, width: roadWidth, height: size.height + 40))
        road.fillColor = SKColor(white: 0.22, alpha: 1)
        road.strokeColor = .clear
        world.addChild(road)

        // Solid white lines on both edges.
        for x in [roadLeft + 4, roadLeft + roadWidth - 4] {
            let edge = SKShapeNode(rect: CGRect(x: x - 2, y: -20, width: 4, height: size.height + 40))
            edge.fillColor = .white
            edge.strokeColor = .clear
            world.addChild(edge)
        }

        // Lane centers: where cars drive.
        laneCenters = (0..<laneCount).map { roadLeft + laneWidth * (CGFloat($0) + 0.5) }
        carSize = CGSize(width: laneWidth * 0.55, height: laneWidth * 0.55 * 1.9)

        // Dashed lines between lanes. They scroll down and loop forever.
        let dashLength: CGFloat = 40, dashGap: CGFloat = 40
        let period = dashLength + dashGap
        let dashCount = Int(size.height / period) + 2
        roadMarkingsCycle = period * CGFloat(dashCount)

        for lane in 1..<laneCount {
            let x = roadLeft + laneWidth * CGFloat(lane)
            for i in 0..<dashCount {
                let dash = SKShapeNode(rectOf: CGSize(width: 4, height: dashLength))
                dash.fillColor = SKColor(white: 0.9, alpha: 1)
                dash.strokeColor = .clear
                dash.position = CGPoint(x: x, y: CGFloat(i) * period)
                world.addChild(dash)
                roadMarkings.append(dash)
            }
        }

        // Bushes on the grass, to feel the speed even better.
        let bushSpacing: CGFloat = 150
        let bushCount = Int(size.height / bushSpacing) + 2
        bushesCycle = bushSpacing * CGFloat(bushCount)
        let sideX = [roadLeft / 2, roadLeft + roadWidth + roadLeft / 2]

        for (side, x) in sideX.enumerated() {
            for i in 0..<bushCount {
                let bush = SKShapeNode(circleOfRadius: max(6, roadLeft * 0.3))
                bush.fillColor = SKColor(red: 0.10, green: 0.38, blue: 0.15, alpha: 1)
                bush.strokeColor = .clear
                // Offset one side so the two sides don't look identical.
                let offset = side == 0 ? 0 : bushSpacing / 2
                bush.position = CGPoint(x: x, y: CGFloat(i) * bushSpacing + offset)
                world.addChild(bush)
                bushes.append(bush)
            }
        }
    }

    private func buildPlayer() {
        player = CarFactory.makeCar(size: carSize, color: .systemRed, isPlayer: true)
        player.zPosition = 10
        world.addChild(player)
        resetPlayer()
    }

    private func resetPlayer() {
        currentLane = laneCount / 2
        player.removeAllActions()
        player.zRotation = 0
        player.setScale(1)
        player.alpha = 1
        player.position = CGPoint(x: laneCenters[currentLane], y: size.height * 0.18)
    }

    // MARK: - Start / restart (called from SwiftUI)

    func startNewGame() {
        // Remove all traffic left from the previous game.
        world.children.filter { $0.name == "traffic" }.forEach { $0.removeFromParent() }
        world.removeAllActions()
        world.position = .zero

        resetPlayer()
        roadSpeed = startSpeed
        elapsed = 0
        timeSinceSpawn = 0
        isCrashing = false
        gameState?.startGame()
    }

    // MARK: - Game loop

    override func update(_ currentTime: TimeInterval) {
        // Time since the last frame (delta time). Capped, so that if the app
        // freezes for a second, cars don't teleport.
        let deltaTime = lastUpdateTime == 0 ? 0 : min(currentTime - lastUpdateTime, 1.0 / 30)
        lastUpdateTime = currentTime

        switch gameState?.phase {
        case .ready:
            // Start screen: the road scrolls slowly, just for the look.
            scrollScenery(by: startSpeed * 0.5 * CGFloat(deltaTime))
        case .playing where !isCrashing:
            updateGame(deltaTime: deltaTime)
        default:
            break
        }
    }

    private func updateGame(deltaTime: TimeInterval) {
        elapsed += deltaTime

        // Difficulty: faster road, more frequent traffic.
        roadSpeed = min(maxSpeed, startSpeed + CGFloat(elapsed) * speedGainPerSecond)
        let distance = roadSpeed * CGFloat(deltaTime)
        scrollScenery(by: distance)

        // Move traffic down. Cars that left the screen are removed (free memory!)
        // and give 1 point.
        var passed: [SKNode] = []
        for car in world.children where car.name == "traffic" {
            car.position.y -= distance * trafficSpeedRatio
            if car.position.y < -carSize.height {
                passed.append(car)
            }
        }
        passed.forEach { $0.removeFromParent() }
        gameState?.score += passed.count

        // Spawn new traffic when it's time.
        timeSinceSpawn += deltaTime
        let interval = max(minSpawnInterval, startSpawnInterval - elapsed * 0.012)
        if timeSinceSpawn >= interval {
            timeSinceSpawn = 0
            spawnTraffic()
        }
    }

    /// Moves the road markings and bushes down; when one leaves the bottom
    /// it jumps back to the top. This "infinite scrolling" trick is used in
    /// almost every endless game.
    private func scrollScenery(by distance: CGFloat) {
        for dash in roadMarkings {
            dash.position.y -= distance
            if dash.position.y < -50 { dash.position.y += roadMarkingsCycle }
        }
        for bush in bushes {
            bush.position.y -= distance
            if bush.position.y < -50 { bush.position.y += bushesCycle }
        }
    }

    private func spawnTraffic() {
        // Usually 1 car, sometimes 2 (more often as time goes by).
        // Never all lanes at once: there must always be a way through.
        let chanceOfTwo = min(0.5, elapsed / 100)
        let carsInRow = Double.random(in: 0..<1) < chanceOfTwo ? 2 : 1
        let lanes = (0..<laneCount).shuffled().prefix(min(carsInRow, laneCount - 1))

        for lane in lanes {
            let color = CarFactory.trafficColors.randomElement() ?? .blue
            let car = CarFactory.makeCar(size: carSize, color: color, isPlayer: false)
            car.name = "traffic"           // a name lets us find these nodes later
            car.position = CGPoint(x: laneCenters[lane], y: size.height + carSize.height)
            car.zPosition = 5
            world.addChild(car)
        }
    }

    // MARK: - Controls

    /// Tap the left half of the screen to go left, the right half to go right.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard gameState?.phase == .playing, !isCrashing, let touch = touches.first else { return }
        let x = touch.location(in: self).x
        changeLane(by: x < size.width / 2 ? -1 : 1)
    }

    private func changeLane(by direction: Int) {
        let newLane = currentLane + direction
        guard (0..<laneCount).contains(newLane) else { return }
        currentLane = newLane

        let move = SKAction.moveTo(x: laneCenters[newLane], duration: 0.14)
        move.timingMode = .easeOut
        // Tilt the car a little while it steers (negative angle = clockwise).
        let tilt = SKAction.sequence([
            .rotate(toAngle: -0.2 * CGFloat(direction), duration: 0.07),
            .rotate(toAngle: 0, duration: 0.12),
        ])
        // A "key" lets us cancel the previous steering if you tap fast.
        player.removeAction(forKey: "steer")
        player.run(.group([move, tilt]), withKey: "steer")
    }

    // MARK: - Collisions

    /// SpriteKit calls this when two bodies whose masks match start touching.
    /// Our masks only allow player ↔ traffic contacts, so this means: CRASH.
    func didBegin(_ contact: SKPhysicsContact) {
        guard gameState?.phase == .playing, !isCrashing else { return }
        crash()
    }

    private func crash() {
        isCrashing = true
        UINotificationFeedbackGenerator().notificationOccurred(.error)

        // 1. The player car spins.
        player.removeAllActions()
        player.run(.group([
            .rotate(byAngle: .pi * 2, duration: 0.6),
            .sequence([.scale(to: 1.25, duration: 0.1), .scale(to: 1, duration: 0.3)]),
        ]))

        // 2. The whole world shakes (4 moves right + 4 left = back to start).
        let shake = SKAction.sequence((0..<8).map { i in
            SKAction.moveBy(x: i.isMultiple(of: 2) ? 12 : -12, y: 0, duration: 0.04)
        })
        world.run(shake)

        // 3. Sparks fly out of the impact point.
        spawnSparks(at: player.position)

        // 4. A red flash over the screen.
        let flash = SKShapeNode(rect: CGRect(origin: .zero, size: size))
        flash.fillColor = .red
        flash.strokeColor = .clear
        flash.alpha = 0
        flash.zPosition = 100
        addChild(flash)
        flash.run(.sequence([
            .fadeAlpha(to: 0.45, duration: 0.06),
            .fadeOut(withDuration: 0.4),
            .removeFromParent(),
        ]))

        // 5. After the animation, tell SwiftUI the game is over.
        run(.sequence([
            .wait(forDuration: 0.9),
            .run { [weak self] in self?.gameState?.endGame() },
        ]))
    }

    private func spawnSparks(at point: CGPoint) {
        for _ in 0..<18 {
            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...7))
            spark.fillColor = [SKColor.orange, .yellow, .red, .white].randomElement()!
            spark.strokeColor = .clear
            spark.position = point
            spark.zPosition = 20
            world.addChild(spark)

            let angle = CGFloat.random(in: 0..<(2 * .pi))
            let distance = CGFloat.random(in: 40...120)
            let move = SKAction.moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: 0.5)
            move.timingMode = .easeOut
            spark.run(.sequence([
                .group([move, .fadeOut(withDuration: 0.5), .scale(to: 0.3, duration: 0.5)]),
                .removeFromParent(),
            ]))
        }
    }
}
