//
//  ContentView.swift
//  TrafficDodge
//
//  SwiftUI hosts the SpriteKit scene (SpriteView) and draws everything that
//  is "interface" on top of it: the score, the start and game-over screens.
//  Games often mix both: SpriteKit for the world, SwiftUI for the menus.
//

import SwiftUI
import SpriteKit

struct ContentView: View {

    @State private var gameState = GameState()
    @State private var scene: GameScene?

    var body: some View {
        ZStack {
            // 1. The game world, full screen.
            GeometryReader { geometry in
                Group {
                    if let scene {
                        SpriteView(scene: scene)
                    } else {
                        Color.black
                    }
                }
                .onAppear { createSceneIfNeeded(size: geometry.size) }
            }
            .ignoresSafeArea()

            // 2. The score (doesn't block taps on the game).
            if gameState.phase == .playing {
                scoreBoard
                    .allowsHitTesting(false)
            }

            // 3. Menus.
            switch gameState.phase {
            case .ready:    startScreen
            case .gameOver: gameOverScreen
            case .playing:  EmptyView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: gameState.phase)
        .statusBarHidden()
    }

    private func createSceneIfNeeded(size: CGSize) {
        guard scene == nil else { return }
        let newScene = GameScene(size: size)
        newScene.scaleMode = .resizeFill   // 1 scene point = 1 screen point
        newScene.gameState = gameState
        scene = newScene
    }

    // MARK: - Score

    private var scoreBoard: some View {
        VStack {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(gameState.score)")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .contentTransition(.numericText())   // nice rolling digits
                    Text("BEST \(gameState.highScore)")
                        .font(.caption.bold())
                        .opacity(0.8)
                }
                Spacer()
            }
            .foregroundStyle(.white)
            .shadow(radius: 3)
            .padding(.horizontal, 24)
            Spacer()
        }
        .animation(.snappy, value: gameState.score)
    }

    // MARK: - Menus

    private var startScreen: some View {
        MenuCard {
            Text("TRAFFIC\nDODGE")
                .font(.system(size: 52, weight: .black, design: .rounded))
                .multilineTextAlignment(.center)
            Text("Tap the LEFT or RIGHT side of the screen\nto change lanes. Don't crash!")
                .font(.callout)
                .multilineTextAlignment(.center)
                .opacity(0.85)
            if gameState.highScore > 0 {
                Text("Best: \(gameState.highScore)")
                    .font(.headline)
            }
            playButton(title: "PLAY")
        }
    }

    private var gameOverScreen: some View {
        MenuCard {
            Text("CRASH!")
                .font(.system(size: 52, weight: .black, design: .rounded))
                .foregroundStyle(.red)
            Text("\(gameState.score) cars dodged")
                .font(.title2.bold())
            if gameState.isNewRecord {
                Label("New record!", systemImage: "trophy.fill")
                    .font(.headline)
                    .foregroundStyle(.yellow)
            } else {
                Text("Best: \(gameState.highScore)")
                    .font(.headline)
            }
            playButton(title: "PLAY AGAIN")
        }
    }

    private func playButton(title: String) -> some View {
        Button {
            scene?.startNewGame()
        } label: {
            Text(title)
                .font(.title3.weight(.heavy))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .tint(.red)
        .padding(.top, 8)
    }
}

/// A reusable dark card centered on the screen. The `@ViewBuilder content`
/// lets us pass any views inside, like VStack does.
struct MenuCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 16) {
                content
            }
            .foregroundStyle(.white)
            .padding(28)
            .frame(maxWidth: 340)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .environment(\.colorScheme, .dark)
            .padding()
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }
}

#Preview {
    ContentView()
}
