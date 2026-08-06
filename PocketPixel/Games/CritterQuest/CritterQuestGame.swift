import Foundation

/// CRITTER QUEST — an original monster-collecting RPG. Explore three areas,
/// catch wild critters in tall grass, battle trainers, and climb to the
/// summit champion. All creatures, moves, and places are original.
final class CritterQuestGame: Cartridge {
    let title = "Critter Quest"
    let subtitle = "Original catch-and-battle RPG"
    let labelColor: UInt32 = 0x3C7BD8

    // MARK: - Modes

    private enum Mode {
        case title
        case starterSelect
        case overworld
        case dialogue
        case menu
        case partyList
        case bag
        case dex
        case battle
    }

    private enum BattleMenu { case main, move, bag, party }

    /// What happens once the message queue drains.
    private enum Continuation {
        case none
        case battleMenu
        case resolveTurn(Int)      // player's chosen move index
        case checkFaints
        case forceSwitch
        case endBattle(Bool)       // player won
        case nextTrainerCritter
        case closeDialogue
        case exitToOverworld
    }

    // MARK: - Palette
    private let uiBG: UInt32 = 0xF8F8F0
    private let uiInk: UInt32 = 0x202028
    private let uiShade: UInt32 = 0x808090
    private let hpGreen: UInt32 = 0x48C848
    private let hpYellow: UInt32 = 0xE8C830
    private let hpRed: UInt32 = 0xE04848

    private let tileSize = 8

    // MARK: - State
    private var mode: Mode = .title
    private var frame = 0
    private var rng = SystemRandomNumberGenerator()

    // Player / world
    private var mapIndex = 0
    private var playerX = 10
    private var playerY = 8
    private var facing: ConsoleButton = .down
    private var walkProgress = 0        // 0 = idle, counts down during a step
    private var walkFromX = 10
    private var walkFromY = 8
    private var stepCount = 0
    private var mapFlash = 0            // brief fade when changing maps

    private var map: WorldMap { WorldData.maps[mapIndex] }

    // Inventory / progress
    private var party: [Critter] = []
    private var orbs = 5
    private var potions = 3
    private var seenSpecies: Set<Int> = []
    private var caughtSpecies: Set<Int> = []
    private var defeatedTrainers: Set<String> = []
    private var talkedTo: Set<String> = []
    private var championBeaten = false

    // Dialogue
    private var messages: [String] = []
    private var currentMessage = ""
    private var revealedChars = 0
    private var continuation: Continuation = .none
    private var messageReturnMode: Mode = .overworld

    // Menus
    private var menuCursor = 0
    private var listCursor = 0
    private var listScroll = 0
    private var starterCursor = 0

    // Battle
    private var battleMenu: BattleMenu = .main
    private var battleCursor = 0
    private var enemy: Critter?
    private var activeIndex = 0
    private var isWildBattle = true
    private var trainerName = ""
    private var trainerTeam: [Critter] = []
    private var trainerNext = 0
    private var trainerRewardOrbs = 0
    private var battleShake = 0
    private var playerFlash = 0
    private var enemyFlash = 0
    private var runAttempts = 0

    private var active: Critter? {
        guard activeIndex >= 0, activeIndex < party.count else { return nil }
        return party[activeIndex]
    }

    // MARK: - Cartridge

    func reset() {
        mode = .title
        frame = 0
        if !SaveManager.hasSave { newGameState() }
    }

    private func newGameState() {
        party = []
        orbs = 5
        potions = 3
        seenSpecies = []
        caughtSpecies = []
        defeatedTrainers = []
        talkedTo = []
        championBeaten = false
        mapIndex = 0
        playerX = 10
        playerY = 8
        walkFromX = 10
        walkFromY = 8
        facing = .down
        stepCount = 0
    }

    func update(input: InputState) {
        frame &+= 1
        if mapFlash > 0 { mapFlash -= 1 }
        if battleShake > 0 { battleShake -= 1 }
        if playerFlash > 0 { playerFlash -= 1 }
        if enemyFlash > 0 { enemyFlash -= 1 }

        switch mode {
        case .title:        updateTitle(input)
        case .starterSelect: updateStarterSelect(input)
        case .overworld:    updateOverworld(input)
        case .dialogue:     updateDialogue(input)
        case .menu:         updateMenu(input)
        case .partyList:    updatePartyList(input)
        case .bag:          updateBag(input)
        case .dex:          updateDex(input)
        case .battle:       updateBattle(input)
        }
    }

    // MARK: - Title

    private func updateTitle(_ input: InputState) {
        if input.justPressed(.start) || input.justPressed(.a) {
            if SaveManager.hasSave, let save = SaveManager.load() {
                applySave(save)
                mode = .overworld
                say(["WELCOME BACK, TRAINER!"], then: .exitToOverworld, returningTo: .overworld)
            } else {
                newGameState()
                mode = .starterSelect
                starterCursor = 0
            }
        }
        // SELECT wipes the save and starts fresh.
        if input.justPressed(.select) {
            SaveManager.clear()
            newGameState()
            mode = .starterSelect
            starterCursor = 0
        }
    }

    private let starterIDs = [1, 3, 5]

    private func updateStarterSelect(_ input: InputState) {
        if input.justPressed(.left) { starterCursor = (starterCursor + 2) % 3 }
        if input.justPressed(.right) { starterCursor = (starterCursor + 1) % 3 }
        if input.justPressed(.a) {
            let starter = Critter(speciesID: starterIDs[starterCursor], level: 5)
            party = [starter]
            seenSpecies.insert(starter.species.id)
            caughtSpecies.insert(starter.species.id)
            activeIndex = 0
            mode = .overworld
            save()
            say(["\(starter.species.name) JOINED YOUR TEAM!",
                 "HEAD SOUTH TO THE MEADOW ROUTE.",
                 "PRESS START FOR THE MENU."],
                then: .exitToOverworld, returningTo: .overworld)
        }
    }

    // MARK: - Overworld

    private func updateOverworld(_ input: InputState) {
        if walkProgress > 0 {
            walkProgress -= 1
            if walkProgress == 0 { arriveOnTile() }
            return
        }

        if input.justPressed(.start) {
            mode = .menu
            menuCursor = 0
            return
        }

        if input.justPressed(.a) {
            interact()
            return
        }

        var dx = 0, dy = 0
        if input.pressed(.up) { dy = -1; facing = .up }
        else if input.pressed(.down) { dy = 1; facing = .down }
        else if input.pressed(.left) { dx = -1; facing = .left }
        else if input.pressed(.right) { dx = 1; facing = .right }

        guard dx != 0 || dy != 0 else { return }

        let nx = playerX + dx
        let ny = playerY + dy
        if map.isSolid(nx, ny) || map.npc(at: nx, ny) != nil { return }

        walkFromX = playerX
        walkFromY = playerY
        playerX = nx
        playerY = ny
        walkProgress = 8
    }

    private func arriveOnTile() {
        stepCount += 1

        if let warp = map.warp(at: playerX, playerY) {
            mapIndex = warp.destMap
            playerX = warp.destX
            playerY = warp.destY
            walkFromX = playerX
            walkFromY = playerY
            mapFlash = 12
            if warp.heals {
                party.forEach { $0.heal() }
                save()
                say(["NURSE PIP: YOUR TEAM IS FULLY HEALED!",
                     "COME BACK ANY TIME."], then: .exitToOverworld, returningTo: .overworld)
            } else {
                save()
                say(["\(map.name)"], then: .exitToOverworld, returningTo: .overworld)
            }
            return
        }

        if map.isTallGrass(playerX, playerY), !map.encounters.isEmpty {
            if Int.random(in: 0..<100, using: &rng) < 12 {
                startWildBattle()
            }
        }
    }

    private func interact() {
        let (dx, dy) = delta(for: facing)
        let tx = playerX + dx
        let ty = playerY + dy

        if let npc = map.npc(at: tx, ty) {
            talkToNPC(npc)
            return
        }

        switch map.tile(tx, ty) {
        case "~":
            say(["THE GRASS RUSTLES..."], then: .exitToOverworld, returningTo: .overworld)
        case "w":
            say(["THE WATER IS DEEP AND CLEAR."], then: .exitToOverworld, returningTo: .overworld)
        case "#":
            say(["A TALL WILLOW TREE."], then: .exitToOverworld, returningTo: .overworld)
        case "M":
            say(["JAGGED ROCK BLOCKS THE WAY."], then: .exitToOverworld, returningTo: .overworld)
        default:
            break
        }
    }

    private func talkToNPC(_ npc: WorldMap.NPC) {
        let key = "\(mapIndex):\(npc.name)"

        if let team = npc.team, !defeatedTrainers.contains(key) {
            var lines = npc.lines
            lines.append("\(npc.name) WANTS TO BATTLE!")
            trainerName = npc.name
            trainerTeam = team.map { Critter(speciesID: $0.0, level: $0.1) }
            trainerNext = 0
            trainerRewardOrbs = npc.givesOrbs
            say(lines, then: .none, returningTo: .overworld)
            continuation = .none
            // Start the battle once the intro finishes.
            pendingTrainerBattle = true
            return
        }

        var lines = npc.lines
        if npc.givesOrbs > 0 && !talkedTo.contains(key) && npc.team == nil {
            talkedTo.insert(key)
            orbs += npc.givesOrbs
            lines.append("YOU RECEIVED \(npc.givesOrbs) CATCH ORBS!")
            save()
        }
        if npc.team != nil && defeatedTrainers.contains(key) {
            lines = ["\(npc.name): GOOD BATTLE! COME BACK ANY TIME."]
        }
        say(lines, then: .exitToOverworld, returningTo: .overworld)
    }

    private var pendingTrainerBattle = false

    private func delta(for dir: ConsoleButton) -> (Int, Int) {
        switch dir {
        case .up: return (0, -1)
        case .down: return (0, 1)
        case .left: return (-1, 0)
        case .right: return (1, 0)
        default: return (0, 1)
        }
    }

    // MARK: - Dialogue

    private func say(_ lines: [String], then cont: Continuation, returningTo returnMode: Mode) {
        messages = lines
        messageReturnMode = returnMode
        continuation = cont
        advanceMessage()
        mode = .dialogue
    }

    /// Queues extra messages during battle without changing the return mode.
    private func queue(_ lines: [String], then cont: Continuation) {
        messages = lines
        continuation = cont
        messageReturnMode = .battle
        advanceMessage()
        mode = .dialogue
    }

    private func advanceMessage() {
        if messages.isEmpty {
            currentMessage = ""
            revealedChars = 0
            finishMessages()
        } else {
            currentMessage = messages.removeFirst()
            revealedChars = 0
        }
    }

    private func updateDialogue(_ input: InputState) {
        if revealedChars < currentMessage.count {
            revealedChars += 2
            if input.pressed(.a) || input.pressed(.b) {
                revealedChars = currentMessage.count
            }
            return
        }
        if input.justPressed(.a) || input.justPressed(.start) {
            advanceMessage()
        }
    }

    private func finishMessages() {
        let cont = continuation
        continuation = .none

        if pendingTrainerBattle {
            pendingTrainerBattle = false
            startTrainerBattle()
            return
        }

        switch cont {
        case .exitToOverworld, .closeDialogue, .none:
            mode = messageReturnMode == .battle ? .battle : messageReturnMode
            if mode == .battle { battleMenu = .main; battleCursor = 0 }
        case .battleMenu:
            mode = .battle
            battleMenu = .main
            battleCursor = 0
        case .resolveTurn(let moveIndex):
            resolveTurn(playerMove: moveIndex)
        case .checkFaints:
            checkFaints()
        case .forceSwitch:
            mode = .partyList
            listCursor = 0
            listScroll = 0
        case .nextTrainerCritter:
            sendNextTrainerCritter()
        case .endBattle(let won):
            endBattle(playerWon: won)
        }
    }

    // MARK: - Start menu

    private let menuItems = ["TEAM", "BAG", "DEX", "SAVE", "CLOSE"]

    private func updateMenu(_ input: InputState) {
        if input.justPressed(.up) { menuCursor = (menuCursor + menuItems.count - 1) % menuItems.count }
        if input.justPressed(.down) { menuCursor = (menuCursor + 1) % menuItems.count }
        if input.justPressed(.b) || input.justPressed(.start) { mode = .overworld; return }
        guard input.justPressed(.a) else { return }

        switch menuItems[menuCursor] {
        case "TEAM":
            mode = .partyList
            listCursor = 0
            listScroll = 0
        case "BAG":
            mode = .bag
            listCursor = 0
        case "DEX":
            mode = .dex
            listCursor = 0
            listScroll = 0
        case "SAVE":
            save()
            say(["GAME SAVED."], then: .exitToOverworld, returningTo: .overworld)
        default:
            mode = .overworld
        }
    }

    // MARK: - Party list

    private func updatePartyList(_ input: InputState) {
        let inBattleSwitch = enemy != nil
        if input.justPressed(.up) && listCursor > 0 { listCursor -= 1 }
        if input.justPressed(.down) && listCursor < party.count - 1 { listCursor += 1 }

        if input.justPressed(.b) {
            if inBattleSwitch {
                // Cannot back out if the active critter has fainted.
                if let a = active, a.isFainted { return }
                mode = .battle
                battleMenu = .main
                battleCursor = 0
            } else {
                mode = .menu
            }
            return
        }

        guard input.justPressed(.a) else { return }

        if inBattleSwitch {
            let chosen = party[listCursor]
            if chosen.isFainted {
                queue(["\(chosen.nickname) HAS NO ENERGY LEFT!"], then: .forceSwitch)
                return
            }
            if listCursor == activeIndex {
                queue(["\(chosen.nickname) IS ALREADY OUT!"], then: .forceSwitch)
                return
            }
            let previouslyFainted = active?.isFainted ?? true
            activeIndex = listCursor
            mode = .battle
            if previouslyFainted {
                queue(["GO, \(chosen.nickname)!"], then: .battleMenu)
            } else {
                // Switching costs the turn: the enemy attacks.
                queue(["GO, \(chosen.nickname)!"], then: .resolveTurn(-1))
            }
        } else {
            mode = .menu
        }
    }

    // MARK: - Bag

    private var bagItems: [(String, Int)] {
        [("CATCH ORB", orbs), ("BERRY POTION", potions)]
    }

    private func updateBag(_ input: InputState) {
        let count = bagItems.count
        if input.justPressed(.up) { listCursor = (listCursor + count - 1) % count }
        if input.justPressed(.down) { listCursor = (listCursor + 1) % count }
        if input.justPressed(.b) { mode = .menu; return }
        guard input.justPressed(.a) else { return }

        if listCursor == 1 {
            usePotionOutOfBattle()
        } else {
            say(["CATCH ORBS ARE FOR WILD CRITTERS.",
                 "USE THEM FROM THE BAG IN BATTLE."], then: .none, returningTo: .bag)
        }
    }

    private func usePotionOutOfBattle() {
        guard potions > 0 else {
            say(["YOU HAVE NO BERRY POTIONS."], then: .none, returningTo: .bag)
            return
        }
        guard let target = party.first(where: { $0.currentHP < $0.maxHP }) else {
            say(["EVERY CRITTER IS AT FULL HEALTH."], then: .none, returningTo: .bag)
            return
        }
        potions -= 1
        let healed = min(20, target.maxHP - target.currentHP)
        target.currentHP += healed
        save()
        say(["\(target.nickname) RECOVERED \(healed) HP!"], then: .none, returningTo: .bag)
    }

    // MARK: - Dex

    private func updateDex(_ input: InputState) {
        if input.justPressed(.up) && listCursor > 0 { listCursor -= 1 }
        if input.justPressed(.down) && listCursor < CritterDex.all.count - 1 { listCursor += 1 }
        if listCursor < listScroll { listScroll = listCursor }
        if listCursor > listScroll + 5 { listScroll = listCursor - 5 }
        if input.justPressed(.b) { mode = .menu }
    }

    // MARK: - Battle start

    private func startWildBattle() {
        guard let wild = rollEncounter() else { return }
        enemy = wild
        isWildBattle = true
        trainerTeam = []
        trainerName = ""
        runAttempts = 0
        seenSpecies.insert(wild.species.id)
        ensureHealthyActive()
        mode = .battle
        battleMenu = .main
        battleCursor = 0
        queue(["A WILD \(wild.species.name) APPEARED!"], then: .battleMenu)
    }

    private func startTrainerBattle() {
        guard !trainerTeam.isEmpty else { return }
        isWildBattle = false
        trainerNext = 0
        runAttempts = 0
        let first = trainerTeam[0]
        enemy = first
        seenSpecies.insert(first.species.id)
        ensureHealthyActive()
        mode = .battle
        battleMenu = .main
        battleCursor = 0
        queue(["\(trainerName) SENT OUT \(first.species.name)!"], then: .battleMenu)
    }

    private func ensureHealthyActive() {
        if let a = active, !a.isFainted { return }
        if let idx = party.firstIndex(where: { !$0.isFainted }) { activeIndex = idx }
    }

    private func rollEncounter() -> Critter? {
        let table = map.encounters
        guard !table.isEmpty else { return nil }
        let total = table.reduce(0) { $0 + $1.3 }
        var roll = Int.random(in: 0..<total, using: &rng)
        for entry in table {
            roll -= entry.3
            if roll < 0 {
                let level = Int.random(in: entry.1...entry.2, using: &rng)
                return Critter(speciesID: entry.0, level: level)
            }
        }
        let last = table[table.count - 1]
        return Critter(speciesID: last.0, level: last.1)
    }

    // MARK: - Battle input

    private func updateBattle(_ input: InputState) {
        guard let me = active, let foe = enemy else {
            mode = .overworld
            return
        }

        switch battleMenu {
        case .main:
            let cols = 2
            if input.justPressed(.left) && battleCursor % cols == 1 { battleCursor -= 1 }
            if input.justPressed(.right) && battleCursor % cols == 0 { battleCursor += 1 }
            if input.justPressed(.up) && battleCursor >= cols { battleCursor -= cols }
            if input.justPressed(.down) && battleCursor < 2 { battleCursor += cols }
            guard input.justPressed(.a) else { return }
            switch battleCursor {
            case 0: battleMenu = .move; battleCursor = 0
            case 1: battleMenu = .bag; battleCursor = 0
            case 2: battleMenu = .party; mode = .partyList; listCursor = activeIndex
            default: attemptRun(me: me, foe: foe)
            }

        case .move:
            let count = me.moves.count
            if count == 0 { battleMenu = .main; return }
            let cols = 2
            if input.justPressed(.left) && battleCursor % cols == 1 { battleCursor -= 1 }
            if input.justPressed(.right) && battleCursor % cols == 0 && battleCursor + 1 < count { battleCursor += 1 }
            if input.justPressed(.up) && battleCursor >= cols { battleCursor -= cols }
            if input.justPressed(.down) && battleCursor + cols < count { battleCursor += cols }
            if input.justPressed(.b) { battleMenu = .main; battleCursor = 0; return }
            guard input.justPressed(.a) else { return }
            if me.pp[battleCursor] <= 0 {
                queue(["NO POWER LEFT FOR THAT MOVE!"], then: .battleMenu)
                return
            }
            let chosen = battleCursor
            battleMenu = .main
            battleCursor = 0
            resolveTurn(playerMove: chosen)

        case .bag:
            let count = 2
            if input.justPressed(.up) { battleCursor = (battleCursor + count - 1) % count }
            if input.justPressed(.down) { battleCursor = (battleCursor + 1) % count }
            if input.justPressed(.b) { battleMenu = .main; battleCursor = 0; return }
            guard input.justPressed(.a) else { return }
            if battleCursor == 0 {
                throwOrb(at: foe)
            } else {
                useBattlePotion(on: me)
            }

        case .party:
            mode = .partyList
        }
    }

    private func attemptRun(me: Critter, foe: Critter) {
        guard isWildBattle else {
            queue(["YOU CAN'T FLEE A TRAINER BATTLE!"], then: .battleMenu)
            return
        }
        runAttempts += 1
        let odds = min(90, 40 + runAttempts * 15 + max(0, me.level - foe.level) * 5)
        if Int.random(in: 0..<100, using: &rng) < odds {
            queue(["YOU GOT AWAY SAFELY!"], then: .endBattle(false))
        } else {
            queue(["YOU COULDN'T ESCAPE!"], then: .resolveTurn(-1))
        }
    }

    // MARK: - Turn resolution

    /// `playerMove` of -1 means the player used their turn on something else.
    private func resolveTurn(playerMove: Int) {
        guard let me = active, let foe = enemy else { return }
        var lines: [String] = []

        let playerFirst = me.level >= foe.level

        func playerAttack() {
            guard playerMove >= 0, playerMove < me.moves.count, !me.isFainted else { return }
            let move = me.moves[playerMove]
            me.pp[playerMove] = max(0, me.pp[playerMove] - 1)
            lines.append("\(me.nickname) USED \(move.name)!")
            let result = applyDamage(move: move, attacker: me, defender: foe)
            if let note = result { lines.append(note) }
            enemyFlash = 12
        }

        func enemyAttack() {
            guard !foe.isFainted, !me.isFainted else { return }
            let idx = chooseEnemyMove(foe: foe, target: me)
            guard idx >= 0 else {
                lines.append("\(foe.species.name) HAS NO MOVES LEFT!")
                return
            }
            let move = foe.moves[idx]
            foe.pp[idx] = max(0, foe.pp[idx] - 1)
            lines.append("FOE \(foe.species.name) USED \(move.name)!")
            let result = applyDamage(move: move, attacker: foe, defender: me)
            if let note = result { lines.append(note) }
            playerFlash = 12
            battleShake = 10
        }

        if playerFirst {
            playerAttack()
            if !foe.isFainted { enemyAttack() }
        } else {
            enemyAttack()
            if !me.isFainted { playerAttack() }
        }

        if lines.isEmpty { lines.append("NOTHING HAPPENED.") }
        queue(lines, then: .checkFaints)
    }

    /// Applies damage and returns an optional effectiveness note.
    private func applyDamage(move: Move, attacker: Critter, defender: Critter) -> String? {
        let eff = move.type.effectiveness(against: defender.species.type)
        // Same-type attack bonus.
        let stab = move.type == attacker.species.type ? 1.5 : 1.0
        let base = Double(2 * attacker.level / 5 + 2) * Double(move.power)
            * Double(attacker.attack) / Double(max(1, defender.defense * 2))
        let variance = Double(Int.random(in: 85...100, using: &rng)) / 100.0
        var damage = Int((base / 6.0 + 2.0) * eff * stab * variance)

        let crit = Int.random(in: 0..<16, using: &rng) == 0
        if crit { damage = Int(Double(damage) * 1.8) }
        damage = max(1, damage)

        defender.currentHP = max(0, defender.currentHP - damage)

        if crit { return "A CRITICAL HIT!" }
        if eff > 1.5 { return "IT'S SUPER EFFECTIVE!" }
        if eff < 0.9 { return "IT'S NOT VERY EFFECTIVE..." }
        return nil
    }

    /// Picks the enemy's best available move (with a little randomness).
    private func chooseEnemyMove(foe: Critter, target: Critter) -> Int {
        var best = -1
        var bestScore = -1.0
        for (i, move) in foe.moves.enumerated() where foe.pp[i] > 0 {
            let eff = move.type.effectiveness(against: target.species.type)
            let stab = move.type == foe.species.type ? 1.5 : 1.0
            let jitter = Double(Int.random(in: 80...120, using: &rng)) / 100.0
            let score = Double(move.power) * eff * stab * jitter
            if score > bestScore {
                bestScore = score
                best = i
            }
        }
        return best
    }

    private func checkFaints() {
        guard let me = active, let foe = enemy else { return }

        if foe.isFainted {
            var lines = [isWildBattle ? "WILD \(foe.species.name) FAINTED!"
                                      : "FOE \(foe.species.name) FAINTED!"]
            let gained = expReward(for: foe)
            let levels = me.gainExp(gained)
            lines.append("\(me.nickname) GAINED \(gained) EXP!")
            if levels > 0 {
                lines.append("\(me.nickname) GREW TO LEVEL \(me.level)!")
            }
            if let evoID = me.pendingEvolution {
                let evolved = evolve(me, into: evoID)
                lines.append("WHAT? \(me.nickname) IS EVOLVING!")
                lines.append("IT BECAME \(evolved.species.name)!")
            }

            if !isWildBattle && trainerNext + 1 < trainerTeam.count {
                queue(lines, then: .nextTrainerCritter)
            } else {
                if !isWildBattle {
                    lines.append("YOU DEFEATED \(trainerName)!")
                    if trainerRewardOrbs > 0 {
                        lines.append("YOU RECEIVED \(trainerRewardOrbs) CATCH ORBS!")
                    }
                }
                queue(lines, then: .endBattle(true))
            }
            return
        }

        if me.isFainted {
            var lines = ["\(me.nickname) FAINTED!"]
            if party.contains(where: { !$0.isFainted }) {
                lines.append("CHOOSE YOUR NEXT CRITTER.")
                queue(lines, then: .forceSwitch)
            } else {
                lines.append("YOU HAVE NO CRITTERS LEFT...")
                lines.append("YOU HURRIED BACK TO WILLOW TOWN.")
                queue(lines, then: .endBattle(false))
            }
            return
        }

        // Both still standing.
        mode = .battle
        battleMenu = .main
        battleCursor = 0
    }

    private func expReward(for foe: Critter) -> Int {
        let base = foe.species.baseHP + foe.species.baseAttack + foe.species.baseDefense
        return max(4, base * foe.level / 12)
    }

    @discardableResult
    private func evolve(_ critter: Critter, into speciesID: Int) -> Critter {
        let evolved = Critter(speciesID: speciesID, level: critter.level)
        evolved.exp = critter.exp
        let ratio = Double(critter.currentHP) / Double(max(1, critter.maxHP))
        evolved.currentHP = max(1, Int(Double(evolved.maxHP) * ratio))
        if let idx = party.firstIndex(where: { $0 === critter }) {
            party[idx] = evolved
        }
        caughtSpecies.insert(speciesID)
        seenSpecies.insert(speciesID)
        return evolved
    }

    private func sendNextTrainerCritter() {
        trainerNext += 1
        guard trainerNext < trainerTeam.count else {
            endBattle(playerWon: true)
            return
        }
        let next = trainerTeam[trainerNext]
        enemy = next
        seenSpecies.insert(next.species.id)
        queue(["\(trainerName) SENT OUT \(next.species.name)!"], then: .battleMenu)
    }

    private func endBattle(playerWon: Bool) {
        // True only for the battle that actually finishes the champion.
        var justBeatChampion = false
        if playerWon && !isWildBattle {
            let key = "\(mapIndex):\(trainerName)"
            defeatedTrainers.insert(key)
            orbs += trainerRewardOrbs
            if trainerName.contains("CHAMPION") && !championBeaten {
                championBeaten = true
                justBeatChampion = true
            }
        }

        let wipedOut = !party.contains(where: { !$0.isFainted })
        enemy = nil
        trainerTeam = []
        battleMenu = .main
        battleCursor = 0

        if wipedOut {
            party.forEach { $0.heal() }
            mapIndex = 0
            playerX = 10
            playerY = 12
            walkFromX = playerX
            walkFromY = playerY
            mapFlash = 12
        }

        ensureHealthyActive()
        save()

        if justBeatChampion {
            mode = .overworld
            say(["YOU ARE THE NEW SUMMIT CHAMPION!",
                 "CRITTERS SEEN: \(seenSpecies.count)/\(CritterDex.all.count)",
                 "CRITTERS CAUGHT: \(caughtSpecies.count)/\(CritterDex.all.count)"],
                then: .exitToOverworld, returningTo: .overworld)
        } else {
            mode = .overworld
        }
    }

    // MARK: - Items in battle

    private func throwOrb(at foe: Critter) {
        guard isWildBattle else {
            queue(["YOU CAN'T CATCH ANOTHER TRAINER'S CRITTER!"], then: .battleMenu)
            return
        }
        guard orbs > 0 else {
            queue(["YOU'RE OUT OF CATCH ORBS!"], then: .battleMenu)
            return
        }
        guard party.count < 6 else {
            queue(["YOUR TEAM IS FULL!"], then: .battleMenu)
            return
        }
        orbs -= 1

        let hpFactor = 1.0 - (Double(foe.currentHP) / Double(foe.maxHP)) * 0.75
        let levelFactor = max(0.35, 1.0 - Double(foe.level) / 45.0)
        let chance = min(0.92, (Double(foe.species.catchRate) / 255.0) * hpFactor * levelFactor + 0.08)

        if Double(Int.random(in: 0..<1000, using: &rng)) / 1000.0 < chance {
            let caught = foe
            party.append(caught)
            caughtSpecies.insert(caught.species.id)
            seenSpecies.insert(caught.species.id)
            save()
            queue(["YOU THREW A CATCH ORB!",
                   "IT SHOOK... AND CLICKED!",
                   "\(caught.species.name) WAS CAUGHT!",
                   "\(caught.species.name) JOINED YOUR TEAM."],
                  then: .endBattle(false))
        } else {
            queue(["YOU THREW A CATCH ORB!",
                   "IT BROKE FREE!"], then: .resolveTurn(-1))
        }
    }

    private func useBattlePotion(on me: Critter) {
        guard potions > 0 else {
            queue(["YOU HAVE NO BERRY POTIONS!"], then: .battleMenu)
            return
        }
        guard me.currentHP < me.maxHP else {
            queue(["\(me.nickname) IS ALREADY HEALTHY!"], then: .battleMenu)
            return
        }
        potions -= 1
        let healed = min(20, me.maxHP - me.currentHP)
        me.currentHP += healed
        queue(["YOU USED A BERRY POTION.",
               "\(me.nickname) RECOVERED \(healed) HP!"], then: .resolveTurn(-1))
    }

    // MARK: - Save

    private func save() {
        SaveManager.save(SaveState(
            mapIndex: mapIndex,
            playerX: playerX,
            playerY: playerY,
            orbs: orbs,
            potions: potions,
            seen: Array(seenSpecies),
            caught: Array(caughtSpecies),
            defeated: Array(defeatedTrainers),
            talked: Array(talkedTo),
            championBeaten: championBeaten,
            party: party.map {
                SaveState.PartyEntry(speciesID: $0.species.id, level: $0.level,
                                     exp: $0.exp, hp: $0.currentHP, pp: $0.pp)
            }
        ))
    }

    private func applySave(_ s: SaveState) {
        mapIndex = min(s.mapIndex, WorldData.maps.count - 1)
        playerX = s.playerX
        playerY = s.playerY
        walkFromX = playerX
        walkFromY = playerY
        orbs = s.orbs
        potions = s.potions
        seenSpecies = Set(s.seen)
        caughtSpecies = Set(s.caught)
        defeatedTrainers = Set(s.defeated)
        talkedTo = Set(s.talked)
        championBeaten = s.championBeaten
        party = s.party.map { entry in
            let c = Critter(speciesID: entry.speciesID, level: entry.level)
            c.exp = entry.exp
            c.currentHP = min(entry.hp, c.maxHP)
            if entry.pp.count == c.pp.count { c.pp = entry.pp }
            return c
        }
        if party.isEmpty { party = [Critter(speciesID: 1, level: 5)] }
        activeIndex = 0
        ensureHealthyActive()
    }

    // MARK: - Drawing

    func draw(on screen: Screen) {
        switch mode {
        case .title:
            drawTitle(screen)
        case .starterSelect:
            drawStarterSelect(screen)
        case .overworld:
            drawOverworld(screen)
        case .dialogue:
            if messageReturnMode == .battle || enemy != nil {
                drawBattleScene(screen)
            } else {
                drawOverworld(screen)
            }
            drawTextBox(screen, String(currentMessage.prefix(revealedChars)))
        case .menu:
            drawOverworld(screen)
            drawStartMenu(screen)
        case .partyList:
            if enemy != nil { drawBattleScene(screen) } else { drawOverworld(screen) }
            drawPartyList(screen)
        case .bag:
            drawOverworld(screen)
            drawBag(screen)
        case .dex:
            drawDex(screen)
        case .battle:
            drawBattleScene(screen)
            drawBattleUI(screen)
        }
    }

    // MARK: Title / starter

    private func drawTitle(_ screen: Screen) {
        screen.clear(0x102840)
        for i in 0..<24 {
            let x = (i * 37 + frame / 3) % 180 - 10
            let y = (i * 53) % 60 + 4
            screen.setPixel(x, y, 0x60A0D0)
        }
        screen.fillRect(0, 100, Screen.width, 44, 0x1E5030)
        for i in 0..<20 {
            screen.fillRect(i * 8 + (frame / 20) % 8 - 8, 100, 2, 4, 0x2E7040)
        }

        screen.drawText("CRITTER", 62, 26, 0xFFE070)
        screen.drawText("QUEST", 70, 38, 0x70D8FF)
        screen.drawText("AN ORIGINAL CATCH RPG", 38, 54, 0x90B0D0)

        drawSpriteScaled(screen, CritterDex.species(1), x: 20, y: 92, scale: 2)
        drawSpriteScaled(screen, CritterDex.species(3), x: 64, y: 92, scale: 2)
        drawSpriteScaled(screen, CritterDex.species(5), x: 108, y: 92, scale: 2)

        if (frame / 30) % 2 == 0 {
            screen.drawText(SaveManager.hasSave ? "PRESS START TO CONTINUE" : "PRESS START",
                            SaveManager.hasSave ? 34 : 58, 74, 0xFFFFFF)
        }
        if SaveManager.hasSave {
            screen.drawText("SELECT: NEW GAME", 46, 84, 0x7080A0)
        }
    }

    private func drawStarterSelect(_ screen: Screen) {
        screen.clear(0x203040)
        screen.drawText("CHOOSE YOUR PARTNER", 40, 10, 0xFFFFFF)

        for (i, id) in starterIDs.enumerated() {
            let sp = CritterDex.species(id)
            let bx = 8 + i * 50
            let selected = i == starterCursor
            screen.fillRect(bx, 24, 44, 62, selected ? 0x405878 : 0x2A3A50)
            screen.drawRectOutline(bx, 24, 44, 62, selected ? 0xFFE070 : 0x506080)
            drawSpriteScaled(screen, sp, x: bx + 6, y: 28, scale: 2)
            screen.drawText(sp.name, bx + 2, 64, 0xFFFFFF)
            screen.drawText(sp.type.rawValue, bx + 2, 74, sp.type.color)
        }

        let chosen = CritterDex.species(starterIDs[starterCursor])
        drawBox(screen, 4, 92, 152, 48)
        drawWrapped(screen, chosen.dexEntry, x: 9, y: 98, width: 35, color: uiInk)
        screen.drawText("A: CHOOSE   L/R: LOOK", 20, 128, uiShade)
    }

    // MARK: Overworld

    private func drawOverworld(_ screen: Screen) {
        screen.clear(0x000000)

        let offsetX = walkProgress > 0 ? (playerX - walkFromX) * (walkProgress) : 0
        let offsetY = walkProgress > 0 ? (playerY - walkFromY) * (walkProgress) : 0

        for y in 0..<map.height {
            for x in 0..<map.width {
                drawTile(screen, map.tile(x, y), x * tileSize, y * tileSize)
            }
        }

        for npc in map.npcs {
            drawNPC(screen, npc)
        }

        // Player, offset backwards from the target tile while stepping.
        let px = playerX * tileSize - offsetX
        let py = playerY * tileSize - offsetY
        drawPlayer(screen, px, py)

        if mapFlash > 0 {
            let alpha = mapFlash
            for y in stride(from: 0, to: Screen.height, by: 1) where y % max(1, 13 - alpha) == 0 {
                screen.fillRect(0, y, Screen.width, 1, 0x000000)
            }
        }

        // Location banner right after a map change.
        if mapFlash > 0 || (mode == .overworld && stepCount == 0) {
            let label = map.name
            let w = label.count * 4 + 8
            screen.fillRect(4, 4, w, 12, 0x000000)
            screen.drawRectOutline(4, 4, w, 12, 0xFFFFFF)
            screen.drawText(label, 8, 8, 0xFFFFFF)
        }
    }

    private func drawTile(_ screen: Screen, _ ch: Character, _ x: Int, _ y: Int) {
        switch ch {
        case ".":
            screen.fillRect(x, y, 8, 8, 0xC8B888)
            screen.setPixel(x + 2, y + 5, 0xB0A070)
            screen.setPixel(x + 6, y + 2, 0xB0A070)
        case ",":
            screen.fillRect(x, y, 8, 8, 0x68B858)
            screen.setPixel(x + 1, y + 6, 0x4C9840)
            screen.setPixel(x + 5, y + 3, 0x4C9840)
        case "~":
            screen.fillRect(x, y, 8, 8, 0x3E9038)
            let sway = (frame / 24 + x / 8) % 2
            for i in 0..<4 {
                let bx = x + i * 2
                screen.fillRect(bx, y + 3, 1, 5, 0x2C7028)
                screen.setPixel(bx + sway, y + 2, 0x58B84C)
            }
        case "F":
            screen.fillRect(x, y, 8, 8, 0x68B858)
            screen.fillRect(x + 3, y + 2, 2, 2, 0xE86890)
            screen.setPixel(x + 4, y + 5, 0x4C9840)
        case "#":
            screen.fillRect(x, y, 8, 8, 0x68B858)
            screen.fillRect(x + 1, y, 6, 6, 0x2C7830)
            screen.fillRect(x + 2, y + 1, 4, 4, 0x3C9040)
            screen.fillRect(x + 3, y + 6, 2, 2, 0x7A5030)
        case "M":
            screen.fillRect(x, y, 8, 8, 0x8A8070)
            screen.fillRect(x + 1, y + 1, 6, 5, 0xA69A88)
            screen.fillRect(x + 2, y + 5, 4, 2, 0x6A6055)
        case "w":
            let phase = (frame / 20 + y / 8) % 2
            screen.fillRect(x, y, 8, 8, 0x3868C8)
            screen.fillRect(x + (phase == 0 ? 1 : 3), y + 2, 3, 1, 0x6898E8)
            screen.fillRect(x + (phase == 0 ? 4 : 2), y + 5, 3, 1, 0x6898E8)
        case "=":
            screen.fillRect(x, y, 8, 8, 0xA07848)
            screen.fillRect(x, y + 3, 8, 1, 0x805830)
        case "R":
            screen.fillRect(x, y, 8, 8, 0xC85850)
            screen.fillRect(x, y + 4, 8, 1, 0xA03830)
        case "B":
            screen.fillRect(x, y, 8, 8, 0xE0D8C0)
            screen.drawRectOutline(x, y, 8, 8, 0xB0A890)
        case "D":
            screen.fillRect(x, y, 8, 8, 0x7A4E28)
            screen.fillRect(x + 1, y + 1, 6, 7, 0x9A6838)
            screen.setPixel(x + 5, y + 4, 0xFFE070)
        case "S":
            screen.fillRect(x, y, 8, 8, 0x68B858)
            screen.fillRect(x + 1, y + 1, 6, 4, 0xD8C088)
            screen.fillRect(x + 3, y + 5, 2, 3, 0x7A5030)
        case "-":
            screen.fillRect(x, y, 8, 8, 0x68B858)
            screen.fillRect(x, y + 3, 8, 2, 0xB09060)
            screen.fillRect(x + 3, y + 1, 2, 6, 0x8A6C44)
        default:
            screen.fillRect(x, y, 8, 8, 0x68B858)
        }
    }

    private func drawPlayer(_ screen: Screen, _ x: Int, _ y: Int) {
        let bob = (walkProgress > 0 && (walkProgress / 2) % 2 == 0) ? 1 : 0
        let hair: UInt32 = 0x503018
        let skin: UInt32 = 0xF0C090
        let shirt: UInt32 = 0xE04848
        let pants: UInt32 = 0x304070

        screen.fillRect(x + 1, y - 2 + bob, 6, 3, hair)
        screen.fillRect(x + 2, y + 1 + bob, 4, 2, skin)
        // Eyes depend on facing.
        switch facing {
        case .down:
            screen.setPixel(x + 2, y + 1 + bob, 0x201010)
            screen.setPixel(x + 5, y + 1 + bob, 0x201010)
        case .left:
            screen.setPixel(x + 2, y + 1 + bob, 0x201010)
        case .right:
            screen.setPixel(x + 5, y + 1 + bob, 0x201010)
        default:
            screen.fillRect(x + 2, y + 1 + bob, 4, 1, hair)
        }
        screen.fillRect(x + 1, y + 3 + bob, 6, 3, shirt)
        screen.fillRect(x + 2, y + 6 + bob, 2, 2, pants)
        screen.fillRect(x + 4, y + 6 + bob, 2, 2, pants)
    }

    private func drawNPC(_ screen: Screen, _ npc: WorldMap.NPC) {
        let x = npc.x * tileSize
        let y = npc.y * tileSize
        let bob = (frame / 30) % 2

        var top: UInt32 = 0x4090C0
        var bottom: UInt32 = 0x304060
        var hairColor: UInt32 = 0x402818

        switch npc.sprite {
        case .villager: top = 0x50A868; bottom = 0x384858
        case .elder:    top = 0xD0D0D8; bottom = 0x707080; hairColor = 0xD8D8E0
        case .trainer:  top = 0xE08830; bottom = 0x483020
        case .nurse:    top = 0xF0F0F0; bottom = 0xE07898; hairColor = 0xE07898
        case .rival:    top = 0x8850C0; bottom = 0x302040; hairColor = 0x201828
        }

        if npc.sprite == .elder && npc.name == "SIGN" {
            // Sign post rather than a person.
            screen.fillRect(x + 1, y + 1, 6, 4, 0xD8C088)
            screen.drawRectOutline(x + 1, y + 1, 6, 4, 0x8A6030)
            screen.fillRect(x + 3, y + 5, 2, 3, 0x7A5030)
            return
        }

        screen.fillRect(x + 1, y - 1 + bob, 6, 3, hairColor)
        screen.fillRect(x + 2, y + 2 + bob, 4, 2, 0xF0C090)
        screen.setPixel(x + 2, y + 2 + bob, 0x201010)
        screen.setPixel(x + 5, y + 2 + bob, 0x201010)
        screen.fillRect(x + 1, y + 4 + bob, 6, 3, top)
        screen.fillRect(x + 2, y + 7 + bob, 4, 1, bottom)
    }

    // MARK: Boxes and text

    private func drawBox(_ screen: Screen, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
        screen.fillRect(x, y, w, h, uiBG)
        screen.drawRectOutline(x, y, w, h, uiInk)
        screen.drawRectOutline(x + 2, y + 2, w - 4, h - 4, uiShade)
    }

    private func drawTextBox(_ screen: Screen, _ text: String) {
        drawBox(screen, 2, 100, 156, 42)
        drawWrapped(screen, text, x: 8, y: 108, width: 36, color: uiInk)
        if revealedChars >= currentMessage.count && (frame / 20) % 2 == 0 {
            screen.fillRect(148, 132, 4, 4, uiInk)
        }
    }

    /// Word-wraps `text` to `width` characters and draws up to three lines.
    private func drawWrapped(_ screen: Screen, _ text: String, x: Int, y: Int, width: Int, color: UInt32) {
        var lines: [String] = []
        var line = ""
        for word in text.split(separator: " ") {
            let candidate = line.isEmpty ? String(word) : line + " " + word
            if candidate.count <= width {
                line = candidate
            } else {
                if !line.isEmpty { lines.append(line) }
                line = String(word)
            }
        }
        if !line.isEmpty { lines.append(line) }
        for (i, l) in lines.prefix(3).enumerated() {
            screen.drawText(l, x, y + i * 9, color)
        }
    }

    private func drawStartMenu(_ screen: Screen) {
        let w = 56
        let x = Screen.width - w - 4
        drawBox(screen, x, 4, w, menuItems.count * 10 + 10)
        for (i, item) in menuItems.enumerated() {
            let iy = 10 + i * 10
            if i == menuCursor {
                screen.drawText(">", x + 5, iy, uiInk)
            }
            screen.drawText(item, x + 11, iy, uiInk)
        }
    }

    private func drawPartyList(_ screen: Screen) {
        screen.fillRect(0, 0, Screen.width, Screen.height, 0x283848)
        screen.drawText("YOUR TEAM", 4, 4, 0xFFFFFF)

        for (i, c) in party.enumerated() {
            let y = 14 + i * 21
            let selected = i == listCursor
            screen.fillRect(2, y, 156, 20, selected ? 0x486888 : 0x3A4A5E)
            screen.drawRectOutline(2, y, 156, 20, selected ? 0xFFE070 : 0x5A6A7E)

            drawSpriteScaled(screen, c.species, x: 4, y: y + 2, scale: 1)
            screen.drawText(c.nickname, 22, y + 2, c.isFainted ? 0xC08080 : 0xFFFFFF)
            screen.drawText("L\(c.level)", 22, y + 11, 0xC0D0E0)
            screen.drawText(c.species.type.rawValue, 46, y + 11, c.species.type.color)

            drawHPBar(screen, x: 88, y: y + 4, width: 62, current: c.currentHP, max: c.maxHP)
            screen.drawText("\(c.currentHP)/\(c.maxHP)", 88, y + 11, 0xE0E8F0)
            if i == activeIndex && enemy != nil {
                screen.drawText("*", 152, y + 2, 0xFFE070)
            }
        }

        screen.drawText(enemy != nil ? "A: SWITCH   B: BACK" : "B: BACK", 4, 134, 0xA0B0C0)
    }

    private func drawBag(_ screen: Screen) {
        drawBox(screen, 8, 20, 144, 104)
        screen.drawText("BAG", 16, 28, uiInk)
        for (i, item) in bagItems.enumerated() {
            let y = 44 + i * 14
            if i == listCursor { screen.drawText(">", 18, y, uiInk) }
            screen.drawText(item.0, 26, y, uiInk)
            screen.drawText("X\(item.1)", 118, y, uiInk)
        }
        screen.drawText("A: USE   B: BACK", 22, 106, uiShade)
    }

    private func drawDex(_ screen: Screen) {
        screen.clear(0x202838)
        screen.drawText("CRITTER DEX  \(caughtSpecies.count)/\(CritterDex.all.count)", 4, 4, 0xFFFFFF)

        for row in 0..<6 {
            let idx = listScroll + row
            guard idx < CritterDex.all.count else { break }
            let sp = CritterDex.all[idx]
            let y = 16 + row * 11
            let selected = idx == listCursor
            if selected { screen.fillRect(2, y - 1, 100, 11, 0x405068) }
            let known = seenSpecies.contains(sp.id)
            let name = known ? sp.name : "-----"
            let mark = caughtSpecies.contains(sp.id) ? "*" : (known ? "." : " ")
            screen.drawText("\(mark)\(String(format: "%02d", sp.id)) \(name)", 4, y, known ? 0xFFFFFF : 0x6A7A8A)
        }

        // Detail panel for the highlighted entry.
        let sp = CritterDex.all[min(listCursor, CritterDex.all.count - 1)]
        if seenSpecies.contains(sp.id) {
            screen.fillRect(104, 14, 54, 54, 0x18202C)
            screen.drawRectOutline(104, 14, 54, 54, 0x506078)
            drawSpriteScaled(screen, sp, x: 108, y: 18, scale: 3)
            screen.drawText(sp.type.rawValue, 108, 58, sp.type.color)
            drawBox(screen, 2, 88, 156, 52)
            drawWrapped(screen, sp.dexEntry, x: 7, y: 95, width: 36, color: uiInk)
            screen.drawText("HP\(sp.baseHP) AT\(sp.baseAttack) DF\(sp.baseDefense)", 7, 124, uiShade)
        } else {
            drawBox(screen, 2, 88, 156, 52)
            drawWrapped(screen, "NO DATA. FIND THIS CRITTER IN THE WILD.", x: 7, y: 100, width: 36, color: uiShade)
        }
        screen.drawText("B: BACK", 118, 4, 0xA0B0C0)
    }

    // MARK: Battle drawing

    private func drawBattleScene(_ screen: Screen) {
        let shake = battleShake > 0 ? ((battleShake / 2) % 2 == 0 ? 1 : -1) : 0

        // Backdrop
        screen.clear(0xB8E0F8)
        screen.fillRect(0, 60, Screen.width, 40, 0x88C868)
        screen.fillRect(0, 96, Screen.width, 8, 0x6AA850)
        // Enemy platform
        screen.fillRect(88, 56, 62, 8, 0x74B058)
        screen.fillRect(92, 60, 54, 4, 0x5C9444)
        // Player platform
        screen.fillRect(6, 92, 68, 10, 0x74B058)
        screen.fillRect(10, 98, 60, 4, 0x5C9444)

        if let foe = enemy {
            if enemyFlash == 0 || (enemyFlash / 3) % 2 == 0 {
                drawSpriteScaled(screen, foe.species, x: 102 + shake, y: 22, scale: 2)
            }
            drawEnemyStatus(screen, foe)
        }

        if let me = active {
            if playerFlash == 0 || (playerFlash / 3) % 2 == 0 {
                drawSpriteScaled(screen, me.species, x: 16, y: 58, scale: 2, backView: true)
            }
            drawPlayerStatus(screen, me)
        }
    }

    private func drawEnemyStatus(_ screen: Screen, _ foe: Critter) {
        drawBox(screen, 4, 6, 84, 26)
        screen.drawText(foe.species.name, 9, 11, uiInk)
        screen.drawText("L\(foe.level)", 68, 11, uiInk)
        drawHPBar(screen, x: 9, y: 22, width: 70, current: foe.currentHP, max: foe.maxHP)
    }

    private func drawPlayerStatus(_ screen: Screen, _ me: Critter) {
        drawBox(screen, 72, 62, 84, 32)
        screen.drawText(me.nickname, 77, 66, uiInk)
        screen.drawText("L\(me.level)", 136, 66, uiInk)
        drawHPBar(screen, x: 77, y: 76, width: 70, current: me.currentHP, max: me.maxHP)
        screen.drawText("\(me.currentHP)/\(me.maxHP)", 77, 84, uiInk)
    }

    private func drawHPBar(_ screen: Screen, x: Int, y: Int, width: Int, current: Int, max maxHP: Int) {
        screen.fillRect(x, y, width, 5, 0x404850)
        screen.drawRectOutline(x, y, width, 5, uiInk)
        let ratio = Double(current) / Double(Swift.max(1, maxHP))
        let filled = Int(Double(width - 2) * Swift.max(0, ratio))
        let color: UInt32 = ratio > 0.5 ? hpGreen : (ratio > 0.2 ? hpYellow : hpRed)
        if filled > 0 {
            screen.fillRect(x + 1, y + 1, filled, 3, color)
        }
    }

    private func drawBattleUI(_ screen: Screen) {
        guard let me = active else { return }

        switch battleMenu {
        case .main:
            drawBox(screen, 2, 100, 156, 42)
            let options = ["FIGHT", "BAG", "TEAM", "RUN"]
            for (i, opt) in options.enumerated() {
                let ox = 14 + (i % 2) * 74
                let oy = 110 + (i / 2) * 16
                if i == battleCursor { screen.drawText(">", ox - 7, oy, uiInk) }
                screen.drawText(opt, ox, oy, uiInk)
            }

        case .move:
            drawBox(screen, 2, 100, 156, 42)
            for (i, move) in me.moves.enumerated() {
                let ox = 12 + (i % 2) * 74
                let oy = 107 + (i / 2) * 13
                if i == battleCursor { screen.drawText(">", ox - 7, oy, uiInk) }
                screen.drawText(move.name, ox, oy, me.pp[i] > 0 ? uiInk : hpRed)
            }
            if battleCursor < me.moves.count {
                let move = me.moves[battleCursor]
                screen.drawText("\(move.type.rawValue) PW\(move.power) PP\(me.pp[battleCursor])",
                                12, 133, uiShade)
            }

        case .bag:
            drawBox(screen, 2, 100, 156, 42)
            let items = [("CATCH ORB", orbs), ("BERRY POTION", potions)]
            for (i, item) in items.enumerated() {
                let oy = 108 + i * 13
                if i == battleCursor { screen.drawText(">", 10, oy, uiInk) }
                screen.drawText("\(item.0) X\(item.1)", 18, oy, uiInk)
            }
            screen.drawText("B: BACK", 110, 133, uiShade)

        case .party:
            break
        }
    }

    // MARK: Sprite scaling

    /// Draws a dex sprite at an integer scale. `backView` mirrors and dims it
    /// slightly so the player's critter reads as facing away.
    private func drawSpriteScaled(_ screen: Screen, _ species: Species, x: Int, y: Int,
                                  scale: Int, backView: Bool = false) {
        let palette = CritterDex.palette(for: species.type)
        let rows = species.sprite
        for (ry, row) in rows.enumerated() {
            let chars = Array(row)
            for (rx, ch) in chars.enumerated() {
                guard ch != ".", ch != " " else { continue }
                guard var color = palette[ch] else { continue }
                if backView {
                    color = CritterDex.darken(color, 0.85)
                }
                let sx = backView ? (chars.count - 1 - rx) : rx
                screen.fillRect(x + sx * scale, y + ry * scale, scale, scale, color)
            }
        }
    }
}

// MARK: - Save state

struct SaveState: Codable {
    struct PartyEntry: Codable {
        let speciesID: Int
        let level: Int
        let exp: Int
        let hp: Int
        let pp: [Int]
    }
    let mapIndex: Int
    let playerX: Int
    let playerY: Int
    let orbs: Int
    let potions: Int
    let seen: [Int]
    let caught: [Int]
    let defeated: [String]
    let talked: [String]
    let championBeaten: Bool
    let party: [PartyEntry]
}

enum SaveManager {
    private static let key = "critterQuest.save.v1"

    static var hasSave: Bool {
        UserDefaults.standard.data(forKey: key) != nil
    }

    static func save(_ state: SaveState) {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func load() -> SaveState? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SaveState.self, from: data)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
