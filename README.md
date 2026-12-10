# 3 · Traffic Dodge

An endless driving game: you drive the red car on a 3-lane road. Tap the **left** or
**right** half of the screen to change lanes and dodge the traffic. Each car you pass = 1
point. The road gets faster and the traffic heavier over time. Crash = spin, sparks, screen
shake and red flash. The best score is saved. No image files: the cars are drawn with code.

## Files, in the order to read and rebuild them

| Order | File | What you learn |
|---|---|---|
| 0 | `TrafficDodge.xcodeproj` | The Xcode project: **double-click it to open and run the app**. It stores the targets and settings (iOS 17, portrait, bundle ID). Xcode edits it for you (blue project icon → **General** / **Build Settings**); don't edit it by hand. |
| 1 | `GameState.swift` | A small `@Observable` model shared by the game and the menus, a state enum (`ready / playing / gameOver`), saving the high score |
| 2 | `CarFactory.swift` | Building a sprite from shapes (`SKShapeNode`), the node tree, physics bodies and **bit masks** |
| 3 | `GameScene.swift` | The heart: `didMove`, the game loop `update(_:)`, **delta time**, infinite scrolling, spawning, touches, `SKAction`s, contacts |
| 4 | `ContentView.swift` | `SpriteView`, SwiftUI overlays on a game, generic views (`MenuCard<Content>`), transitions |
| 5 | `TrafficDodgeApp.swift` | Entry point |

**Suggested rebuild path:** (a) a gray road with a red square you can move between 3 lanes →
(b) scrolling lane dashes → (c) falling squares → (d) contacts = game over → (e) score and
menus → (f) nice car drawings, effects and difficulty.

## Concepts to really understand
- **Delta time.** Things move by `speed × deltaTime`, never "5 points per frame",
  otherwise the game runs twice as fast on a 120 Hz iPhone.
- **Infinite scrolling.** The road doesn't move: the dashes move down and jump back to the
  top when they leave the screen.
- **Bit masks.** `categoryBitMask` = what I am; `contactTestBitMask` = who I want to be told
  about; `collisionBitMask` = who I bounce on (0 = nobody).
- **Clean up.** Cars that leave the screen are removed, or memory and CPU use grow forever.
- **Game feel.** Tilting the car, haptics, shake and flash cost a few lines and make the
  game feel 10× better. Try removing them to see the difference.

## Exercises (easy → hard)
1. Change the tuning numbers at the top of `GameScene` (speed, lanes, spawn rate). Try 4 lanes.
2. Use **swipes** instead of taps (`UISwipeGestureRecognizer` added in `didMove`).
3. Add coins to collect in free lanes (a new physics category!).
4. "Near miss" bonus: +2 points when you pass a car in the next lane very closely.
5. Add sounds: engine loop and crash (`SKAudioNode`, `SKAction.playSoundFileNamed`).
6. Replace the drawn cars with images from an asset pack (`SKSpriteNode(imageNamed:)`).
7. A pause button, and pausing automatically when the app goes to background (`scenePhase`).
8. Add Game Center leaderboards.
