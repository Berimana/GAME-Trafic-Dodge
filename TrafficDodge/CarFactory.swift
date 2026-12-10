//
//  CarFactory.swift
//  TrafficDodge
//
//  Draws cars with code (no image files needed), by stacking simple shapes.
//  Later, you can replace this with real images:  SKSpriteNode(imageNamed: "car")
//

import SpriteKit

enum CarFactory {

    /// Physics categories are bit masks: each category is one bit.
    /// SpriteKit uses them to know WHO can touch WHOM.
    enum Category {
        static let player: UInt32 = 1 << 0   // 0001
        static let traffic: UInt32 = 1 << 1  // 0010
    }

    static let trafficColors: [SKColor] = [
        .systemBlue, .systemGreen, .systemYellow, .systemPurple,
        .systemOrange, .systemTeal, .white, .systemPink,
    ]

    /// Builds a car pointing UP. Traffic cars are the same, rotated if needed.
    static func makeCar(size: CGSize, color: SKColor, isPlayer: Bool) -> SKNode {
        let car = SKNode()
        let w = size.width, h = size.height

        // Wheels (drawn first so they are under the body).
        for x in [-w / 2, w / 2] {
            for y in [h * 0.28, -h * 0.28] {
                let wheel = SKShapeNode(rectOf: CGSize(width: w * 0.18, height: h * 0.2),
                                        cornerRadius: 3)
                wheel.fillColor = .black
                wheel.strokeColor = .clear
                wheel.position = CGPoint(x: x, y: y)
                car.addChild(wheel)
            }
        }

        // Body.
        let body = SKShapeNode(rectOf: size, cornerRadius: w * 0.3)
        body.fillColor = color
        body.strokeColor = color.withAlphaComponent(0.6)
        body.lineWidth = 2
        car.addChild(body)

        // Windshield (front) and rear window.
        let glass = SKColor(white: 0.12, alpha: 0.85)
        let windshield = SKShapeNode(rectOf: CGSize(width: w * 0.72, height: h * 0.17), cornerRadius: 4)
        windshield.fillColor = glass
        windshield.strokeColor = .clear
        windshield.position = CGPoint(x: 0, y: h * 0.14)
        car.addChild(windshield)

        let rearWindow = SKShapeNode(rectOf: CGSize(width: w * 0.66, height: h * 0.11), cornerRadius: 4)
        rearWindow.fillColor = glass
        rearWindow.strokeColor = .clear
        rearWindow.position = CGPoint(x: 0, y: -h * 0.27)
        car.addChild(rearWindow)

        // Headlights (front) and tail lights (back).
        for x in [-w * 0.3, w * 0.3] {
            let headlight = SKShapeNode(circleOfRadius: w * 0.09)
            headlight.fillColor = .init(red: 1, green: 0.95, blue: 0.6, alpha: 1)
            headlight.strokeColor = .clear
            headlight.position = CGPoint(x: x, y: h / 2 - w * 0.12)
            car.addChild(headlight)

            let tailLight = SKShapeNode(rectOf: CGSize(width: w * 0.2, height: h * 0.04), cornerRadius: 2)
            tailLight.fillColor = .red
            tailLight.strokeColor = .clear
            tailLight.position = CGPoint(x: x, y: -h / 2 + h * 0.04)
            car.addChild(tailLight)
        }

        // A racing stripe for the player, so it is easy to recognize.
        if isPlayer {
            let stripe = SKShapeNode(rectOf: CGSize(width: w * 0.14, height: h * 0.9))
            stripe.fillColor = .white.withAlphaComponent(0.85)
            stripe.strokeColor = .clear
            body.addChild(stripe)   // children are drawn on top of their parent
        }

        // PHYSICS BODY: used only to DETECT contacts (no bouncing).
        // It is a bit smaller than the drawing: a "forgiving" hitbox feels fairer.
        let hitbox = CGSize(width: w * 0.85, height: h * 0.9)
        let physics = SKPhysicsBody(rectangleOf: hitbox)
        physics.affectedByGravity = false
        physics.allowsRotation = false
        physics.categoryBitMask = isPlayer ? Category.player : Category.traffic
        physics.contactTestBitMask = isPlayer ? Category.traffic : Category.player
        physics.collisionBitMask = 0          // never push each other
        car.physicsBody = physics

        return car
    }
}
