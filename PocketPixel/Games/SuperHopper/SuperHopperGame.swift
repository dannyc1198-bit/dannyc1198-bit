import Foundation

/// SUPER HOPPER — an original side-scrolling platformer starring Hopper the
/// frog. Run right, bounce on Grumblers, grab gems, reach the flag.
final class SuperHopperGame: Cartridge {
    let title = "Super Hopper"
    let subtitle = "Original platform action"
    let labelColor: UInt32 = 0xD84040

    // MARK: - Palette
    private let skyColor: UInt32 = 0x8FD3FF
    private let groundColor: UInt32 = 0x9C5A2E
    private let groundTop: UInt32 = 0x4CB84C
    private let brickColor: UInt32 = 0xC97B3D
    private let blockColor: UInt32 = 0xE8B23A
    private let usedBlockColor: UInt32 = 0x8A7A5A
    private let gemColor: UInt32 = 0x35C4E8
    private let flagPole: UInt32 = 0xCFCFCF
    private let flagColor: UInt32 = 0x30C060
    private let spikeColor: UInt32 = 0x8A8A9A
    private let hudColor: UInt32 = 0xFFFFFF

    private let tile = 8

    // MARK: - Sprites (original pixel art)
    private lazy var hopperSprite = Sprite([
        "..GGGG..",
        ".GWGWGG.",
        ".GBGBGG.",
        "GGGGGGGG",
        ".GYYYYG.",
        ".GYYYYG.",
        ".GG..GG.",
        "GG....GG",
    ], palette: ["G": 0x30A030, "W": 0xFFFFFF, "B": 0x101010, "Y": 0xE8D8A0])

    private lazy var hopperJumpSprite = Sprite([
        "..GGGG..",
        ".GWGWGG.",
        ".GBGBGG.",
        "GGGGGGGG",
        ".GYYYYG.",
        "GGYYYYGG",
        "G......G",
        "........",
    ], palette: ["G": 0x30A030, "W": 0xFFFFFF, "B": 0x101010, "Y": 0xE8D8A0])

    private lazy var grumblerSprite = Sprite([
        "..PPPP..",
        ".PPPPPP.",
        "PWBPPBWP",
        "PPPPPPPP",
        ".PPPPPP.",
        ".PDDDDP.",
        "PP.PP.PP",
        "........",
    ], palette: ["P": 0xA05AC8, "W": 0xFFFFFF, "B": 0x101010, "D": 0x70309A])

    private lazy var gemSprite = Sprite([
        "..CC..",
        ".CWWC.",
        "CWWWWC",
        "CWWWWC",
        ".CWWC.",
        "..CC..",
    ], palette: ["C": 0x2098C8, "W": 0x70E0FF])

    // MARK: - Level data ('#' ground, 'B' brick, '?' gem block, 'o' gem,
    // 'E' enemy, '^' spike, 'P' player start, 'F' flag, '|' pillar)
    private let levels: [[String]] = [
        [
            "....................................................................................................",
            "....................................................................................................",
            "....................................................................................................",
            "..........o.o..............o...............................o.o.....................................",
            "..........BBB.......?...B?B?B..............BBB.........o..BBBBB..........o.o.o.....................",
            "....................................................................................................",
            "................................................o.o................................................",
            "...............................|..............BBBB..........................BB....................",
            "..P............................||......E.................E.........E........BBB...........F.......",
            ".......o..o....E....^..........||..............^^.................o.o.......BBBB..................",
            "####################...####################...#############################################........",
            "####################...####################...#############################################........",
        ],
        [
            "....................................................................................................",
            "..........o.........................o.o.o..........................................................",
            ".........BBB.......................BBBBBBB.................o.o.....................................",
            "....................o.......................................BB..........?.?........................",
            "..............?....BB..............................o.o.............................................",
            "..................................E................BBBB............................................",
            "..........................BB..............BB...............................o.o.o..................",
            "......................BB......................................BB..........BBBBB...................",
            "..P..........E....BB..............^^...E..........E......BB.....................E.........F.......",
            "..........o.......................^^......o.o.............................^^......................",
            "##############...########....###########...##########...####...###########^^###############........",
            "##############...########....###########...##########...####...###########^^###############........",
        ],
        [
            "....................................................................................................",
            "....o.o.o...........................................................................................",
            "...BBBBBBB.....................o.o..................?.?.?...........................................",
            "..............................BBBB.................................................................",
            ".........E...............................BB....................o.o.o...............................",
            "........BBBB.........o.................BB..........BB.........BBBBBB................................",
            "....................BB..............BB......E........BB.....................E.E....................",
            "..................BB......^^......BB..........................BB...........BBBBB..................",
            "..P..............BB.......^^....BB.....E..............E..........E.......................F........",
            "......E.....o.o......E....^^..........................................o.o..........................",
            "###########################^^##########...################...##############################........",
            "###########################^^##########...################...##############################........",
        ],
    ]

    // MARK: - State
    private enum Phase { case title, playing, levelClear, dead, gameOver, win }
    private var phase: Phase = .title

    private var levelIndex = 0
    private var grid: [[Character]] = []
    private var levelWidth = 0
    private var levelHeight = 0

    private var px: Double = 0, py: Double = 0
    private var vx: Double = 0, vy: Double = 0
    private var onGround = false
    private var facingRight = true

    private struct Enemy { var x: Double; var y: Double; var dir: Double; var alive: Bool }
    private var enemies: [Enemy] = []

    private var cameraX = 0
    private var score = 0
    private var lives = 3
    private var timerFrames = 0
    private var stateTimer = 0
    private var animFrame = 0

    // MARK: - Cartridge
    func reset() {
        phase = .title
        score = 0
        lives = 3
        levelIndex = 0
        loadLevel(0)
    }

    private func loadLevel(_ index: Int) {
        levelIndex = index
        grid = levels[index].map { Array($0) }
        levelHeight = grid.count
        levelWidth = grid.map { $0.count }.max() ?? 0
        // Pad rows so the grid is rectangular.
        for r in 0..<grid.count where grid[r].count < levelWidth {
            grid[r].append(contentsOf: Array(repeating: ".", count: levelWidth - grid[r].count))
        }
        enemies = []
        for row in 0..<levelHeight {
            for col in 0..<levelWidth {
                let ch = grid[row][col]
                if ch == "P" {
                    px = Double(col * tile)
                    py = Double(row * tile)
                    grid[row][col] = "."
                } else if ch == "E" {
                    enemies.append(Enemy(x: Double(col * tile), y: Double(row * tile), dir: -1, alive: true))
                    grid[row][col] = "."
                }
            }
        }
        vx = 0; vy = 0
        cameraX = 0
        timerFrames = 60 * 200
    }

    func update(input: InputState) {
        animFrame &+= 1
        switch phase {
        case .title:
            if input.justPressed(.start) || input.justPressed(.a) {
                score = 0
                lives = 3
                loadLevel(0)
                phase = .playing
            }
        case .playing:
            updatePlaying(input: input)
        case .levelClear:
            stateTimer -= 1
            if stateTimer <= 0 {
                if levelIndex + 1 < levels.count {
                    loadLevel(levelIndex + 1)
                    phase = .playing
                } else {
                    phase = .win
                }
            }
        case .dead:
            stateTimer -= 1
            if stateTimer <= 0 {
                if lives > 0 {
                    loadLevel(levelIndex)
                    phase = .playing
                } else {
                    phase = .gameOver
                }
            }
        case .gameOver, .win:
            if input.justPressed(.start) {
                reset()
            }
        }
    }

    private func updatePlaying(input: InputState) {
        timerFrames -= 1
        if timerFrames <= 0 { kill(); return }

        // Horizontal movement
        let running = input.pressed(.b)
        let maxSpeed: Double = running ? 2.1 : 1.3
        let accel: Double = 0.18
        if input.pressed(.left) {
            vx = max(vx - accel, -maxSpeed)
            facingRight = false
        } else if input.pressed(.right) {
            vx = min(vx + accel, maxSpeed)
            facingRight = true
        } else {
            vx *= 0.8
            if abs(vx) < 0.05 { vx = 0 }
        }

        // Jump
        if input.justPressed(.a) && onGround {
            vy = -4.4
            onGround = false
        }
        // Variable jump height: releasing A cuts upward speed.
        if !input.pressed(.a) && vy < -1.5 {
            vy = -1.5
        }

        vy = min(vy + 0.26, 4.0)

        moveAndCollide()

        // Fell off the world
        if py > Double(Screen.height + 16) { kill(); return }

        // Tile interactions at player center
        let centerCol = Int((px + 4) / Double(tile))
        let centerRow = Int((py + 4) / Double(tile))
        if let ch = tileAt(centerCol, centerRow) {
            if ch == "o" {
                setTile(centerCol, centerRow, ".")
                score += 50
            } else if ch == "F" || ch == "|" && tileAt(centerCol, centerRow - 1) == "F" {
                score += max(0, timerFrames / 60)
                stateTimer = 120
                phase = .levelClear
                return
            } else if ch == "^" {
                kill(); return
            }
        }
        // Flag check across the whole column the player occupies
        for r in 0..<levelHeight where tileAt(centerCol, r) == "F" {
            if abs(Double(r * tile) - py) < 80 {
                score += max(0, timerFrames / 60)
                stateTimer = 120
                phase = .levelClear
                return
            }
        }

        updateEnemies()

        // Camera follows player
        cameraX = max(0, min(Int(px) - 60, levelWidth * tile - Screen.width))
    }

    private func updateEnemies() {
        for i in 0..<enemies.count {
            guard enemies[i].alive else { continue }
            var e = enemies[i]
            e.x += e.dir * 0.5
            // Turn around at walls or ledges
            let aheadCol = Int((e.x + (e.dir > 0 ? 8 : -1)) / Double(tile))
            let footRow = Int((e.y + 9) / Double(tile))
            let bodyRow = Int((e.y + 4) / Double(tile))
            if isSolid(aheadCol, bodyRow) || !isSolid(aheadCol, footRow) {
                e.dir = -e.dir
                e.x += e.dir
            }
            enemies[i] = e

            // Player collision
            let dx = abs((px + 4) - (e.x + 4))
            let dy = (py + 4) - (e.y + 4)
            if dx < 7 && abs(dy) < 7 {
                if vy > 0.5 && dy < -2 {
                    enemies[i].alive = false
                    vy = -3.2
                    score += 100
                } else {
                    kill()
                    return
                }
            }
        }
    }

    private func kill() {
        lives -= 1
        stateTimer = 90
        phase = .dead
    }

    // MARK: - Collision
    private func tileAt(_ col: Int, _ row: Int) -> Character? {
        guard col >= 0, col < levelWidth, row >= 0, row < levelHeight else { return nil }
        return grid[row][col]
    }

    private func setTile(_ col: Int, _ row: Int, _ ch: Character) {
        guard col >= 0, col < levelWidth, row >= 0, row < levelHeight else { return }
        grid[row][col] = ch
    }

    private func isSolid(_ col: Int, _ row: Int) -> Bool {
        guard let ch = tileAt(col, row) else { return col < 0 }
        return ch == "#" || ch == "B" || ch == "?" || ch == "|" || ch == "U"
    }

    private func moveAndCollide() {
        // Horizontal
        px += vx
        if vx > 0 {
            let col = Int((px + 7) / Double(tile))
            if collidesVertically(col) {
                px = Double(col * tile) - 8
                vx = 0
            }
        } else if vx < 0 {
            let col = Int(px / Double(tile))
            if collidesVertically(col) {
                px = Double((col + 1) * tile)
                vx = 0
            }
        }

        // Vertical
        py += vy
        onGround = false
        if vy > 0 {
            let row = Int((py + 8) / Double(tile))
            if collidesHorizontally(row) {
                py = Double(row * tile) - 8
                vy = 0
                onGround = true
            }
        } else if vy < 0 {
            let row = Int(py / Double(tile))
            if collidesHorizontally(row) {
                // Bonk: hitting a '?' block from below yields a gem.
                let c0 = Int((px + 1) / Double(tile))
                let c1 = Int((px + 6) / Double(tile))
                for c in c0...c1 where tileAt(c, row) == "?" {
                    setTile(c, row, "U")
                    score += 50
                }
                py = Double((row + 1) * tile)
                vy = 0.2
            }
        }
    }

    private func collidesVertically(_ col: Int) -> Bool {
        let r0 = Int((py + 1) / Double(tile))
        let r1 = Int((py + 7) / Double(tile))
        for r in r0...r1 where isSolid(col, r) { return true }
        return false
    }

    private func collidesHorizontally(_ row: Int) -> Bool {
        let c0 = Int((px + 1) / Double(tile))
        let c1 = Int((px + 6) / Double(tile))
        for c in c0...c1 where isSolid(c, row) { return true }
        return false
    }

    // MARK: - Drawing
    func draw(on screen: Screen) {
        switch phase {
        case .title:
            drawTitle(screen)
        case .gameOver:
            screen.clear(0x181820)
            screen.drawText("GAME OVER", 62, 60, 0xE05050)
            screen.drawText("SCORE: \(score)", 58, 76, hudColor)
            screen.drawText("PRESS START", 58, 96, 0x9090A0)
        case .win:
            screen.clear(0x183048)
            screen.drawText("YOU SAVED THE POND!", 42, 52, 0x60E080)
            screen.drawText("FINAL SCORE: \(score)", 46, 70, hudColor)
            screen.drawText("THANKS FOR PLAYING", 44, 88, 0x80C0E0)
            screen.drawText("PRESS START", 58, 106, 0x9090A0)
        default:
            drawWorld(screen)
            if phase == .levelClear {
                screen.fillRect(30, 60, 100, 22, 0x102030)
                screen.drawRectOutline(30, 60, 100, 22, hudColor)
                screen.drawText("STAGE CLEAR!", 56, 68, 0xFFE060)
            }
            if phase == .dead {
                screen.fillRect(30, 60, 100, 22, 0x301018)
                screen.drawRectOutline(30, 60, 100, 22, hudColor)
                screen.drawText(lives > 0 ? "OUCH!" : "NO LIVES LEFT", lives > 0 ? 70 : 54, 68, 0xF0A0A0)
            }
        }
    }

    private func drawTitle(_ screen: Screen) {
        screen.clear(0x203858)
        screen.fillRect(0, 110, Screen.width, 34, 0x2E5E2E)
        screen.drawText("SUPER", 66, 30, 0x70E070)
        screen.drawText("HOPPER", 64, 40, 0xFFE060)
        screen.drawSprite(hopperSprite, 76, 96)
        screen.drawText("AN ORIGINAL ADVENTURE", 38, 60, 0x90B0D0)
        if (animFrame / 30) % 2 == 0 {
            screen.drawText("PRESS START", 58, 76, 0xFFFFFF)
        }
    }

    private func drawWorld(_ screen: Screen) {
        screen.clear(skyColor)

        // Distant hills (parallax)
        let hillOffset = cameraX / 3
        for h in 0..<6 {
            let hx = h * 70 - (hillOffset % 70)
            screen.fillRect(hx, 96, 40, 20, 0x6FBF6F)
            screen.fillRect(hx + 8, 88, 24, 10, 0x6FBF6F)
        }

        let firstCol = cameraX / tile
        let lastCol = min(levelWidth - 1, (cameraX + Screen.width) / tile + 1)
        guard firstCol <= lastCol else { return }

        for row in 0..<levelHeight {
            for col in firstCol...lastCol {
                guard let ch = tileAt(col, row) else { continue }
                let x = col * tile - cameraX
                let y = row * tile + (Screen.height - levelHeight * tile)
                switch ch {
                case "#":
                    screen.fillRect(x, y, tile, tile, groundColor)
                    if tileAt(col, row - 1) != "#" {
                        screen.fillRect(x, y, tile, 3, groundTop)
                    }
                case "B":
                    screen.fillRect(x, y, tile, tile, brickColor)
                    screen.fillRect(x, y + 3, tile, 1, 0x8A5428)
                    screen.fillRect(x + 3, y, 1, 4, 0x8A5428)
                case "?":
                    screen.fillRect(x, y, tile, tile, blockColor)
                    screen.drawText("?", x + 2, y + 1, 0x805010)
                case "U":
                    screen.fillRect(x, y, tile, tile, usedBlockColor)
                case "|":
                    screen.fillRect(x + 1, y, tile - 2, tile, 0x3AA05A)
                case "o":
                    screen.drawSprite(gemSprite, x + 1, y + 1)
                case "^":
                    for i in 0..<4 {
                        screen.fillRect(x + i, y + tile - 1 - i, tile - i * 2, 1, spikeColor)
                    }
                case "F":
                    screen.fillRect(x + 3, y, 2, tile, flagPole)
                    screen.fillRect(x + 5, y, 6, 4, flagColor)
                default:
                    break
                }
            }
        }

        let yOffset = Screen.height - levelHeight * tile

        // Enemies
        for e in enemies where e.alive {
            let ex = Int(e.x) - cameraX
            if ex > -10 && ex < Screen.width + 10 {
                screen.drawSprite(grumblerSprite, ex, Int(e.y) + yOffset, flipX: e.dir > 0)
            }
        }

        // Player
        let sprite = onGround ? hopperSprite : hopperJumpSprite
        screen.drawSprite(sprite, Int(px) - cameraX, Int(py) + yOffset, flipX: !facingRight)

        // HUD
        screen.fillRect(0, 0, Screen.width, 10, 0x102030)
        screen.drawText("SCORE \(score)", 3, 2, hudColor)
        screen.drawText("*\(lives)", 84, 2, 0x70E070)
        screen.drawText("T\(max(0, timerFrames / 60))", 110, 2, hudColor)
        screen.drawText("L\(levelIndex + 1)", 142, 2, 0xFFE060)
    }
}
