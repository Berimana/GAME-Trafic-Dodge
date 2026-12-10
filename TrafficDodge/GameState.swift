//
//  GameState.swift
//  TrafficDodge
//
//  The shared state between the game world (SpriteKit) and the menus (SwiftUI).
//  The scene WRITES the score and the phase, SwiftUI READS them to draw
//  the score label, the start screen and the game-over screen.
//

import Foundation
import Observation

@Observable
final class GameState {

    enum Phase {
        case ready      // start screen
        case playing
        case gameOver
    }

    var phase: Phase = .ready
    var score = 0
    private(set) var highScore = UserDefaults.standard.integer(forKey: "highScore")
    /// true when the last game beat the previous record.
    private(set) var isNewRecord = false

    func startGame() {
        score = 0
        isNewRecord = false
        phase = .playing
    }

    func endGame() {
        phase = .gameOver
        if score > highScore {
            highScore = score
            isNewRecord = true
            UserDefaults.standard.set(highScore, forKey: "highScore")
        }
    }
}
