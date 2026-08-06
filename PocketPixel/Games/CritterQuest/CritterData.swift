import Foundation

// MARK: - Types

enum CritterType: String {
    case leaf, ember, tide, spark, stone, wind

    var color: UInt32 {
        switch self {
        case .leaf:  return 0x4CB84C
        case .ember: return 0xE05A28
        case .tide:  return 0x3878D8
        case .spark: return 0xE8C830
        case .stone: return 0xA08050
        case .wind:  return 0x90C8D8
        }
    }

    /// Damage multiplier of this (attacking) type against `defender`.
    func effectiveness(against defender: CritterType) -> Double {
        switch (self, defender) {
        case (.leaf, .tide), (.leaf, .stone): return 2.0
        case (.leaf, .ember), (.leaf, .wind): return 0.5
        case (.ember, .leaf), (.ember, .wind): return 2.0
        case (.ember, .tide), (.ember, .stone): return 0.5
        case (.tide, .ember), (.tide, .stone): return 2.0
        case (.tide, .leaf), (.tide, .spark): return 0.5
        case (.spark, .tide), (.spark, .wind): return 2.0
        case (.spark, .leaf), (.spark, .stone): return 0.5
        case (.stone, .ember), (.stone, .spark): return 2.0
        case (.stone, .leaf), (.stone, .tide): return 0.5
        case (.wind, .leaf), (.wind, .stone): return 2.0
        case (.wind, .spark), (.wind, .ember): return 0.5
        default: return 1.0
        }
    }
}

// MARK: - Moves

struct Move {
    let name: String
    let type: CritterType
    let power: Int
    let maxPP: Int
}

enum MoveDex {
    static let all: [String: Move] = [
        "TACKLE":   Move(name: "TACKLE",   type: .stone, power: 8,  maxPP: 30),
        "SCRATCH":  Move(name: "SCRATCH",  type: .stone, power: 9,  maxPP: 28),
        "VINE WHIP": Move(name: "VINE WHIP", type: .leaf, power: 12, maxPP: 20),
        "LEAF STORM": Move(name: "LEAF STORM", type: .leaf, power: 18, maxPP: 8),
        "SEED SHOT": Move(name: "SEED SHOT", type: .leaf, power: 10, maxPP: 24),
        "FLAME JAB": Move(name: "FLAME JAB", type: .ember, power: 12, maxPP: 20),
        "CINDER":   Move(name: "CINDER",   type: .ember, power: 9,  maxPP: 26),
        "BLAZE OUT": Move(name: "BLAZE OUT", type: .ember, power: 18, maxPP: 8),
        "BUBBLE":   Move(name: "BUBBLE",   type: .tide,  power: 9,  maxPP: 26),
        "WAVE CRASH": Move(name: "WAVE CRASH", type: .tide, power: 17, maxPP: 9),
        "SPLASH JET": Move(name: "SPLASH JET", type: .tide, power: 12, maxPP: 20),
        "ZAP":      Move(name: "ZAP",      type: .spark, power: 11, maxPP: 22),
        "THUNDERCLAP": Move(name: "THUNDERCLAP", type: .spark, power: 18, maxPP: 8),
        "ROCK TOSS": Move(name: "ROCK TOSS", type: .stone, power: 12, maxPP: 20),
        "BOULDER":  Move(name: "BOULDER",  type: .stone, power: 17, maxPP: 9),
        "GUST":     Move(name: "GUST",     type: .wind,  power: 10, maxPP: 24),
        "CYCLONE":  Move(name: "CYCLONE",  type: .wind,  power: 17, maxPP: 9),
        "PECK":     Move(name: "PECK",     type: .wind,  power: 9,  maxPP: 26),
    ]

    static func get(_ name: String) -> Move {
        all[name] ?? Move(name: "TACKLE", type: .stone, power: 8, maxPP: 30)
    }
}

// MARK: - Species

struct Species {
    let id: Int
    let name: String
    let type: CritterType
    let baseHP: Int
    let baseAttack: Int
    let baseDefense: Int
    let catchRate: Int          // 1-255, higher = easier
    let learnset: [(Int, String)]  // level -> move
    let evolvesAt: Int?
    let evolvesInto: Int?
    let sprite: [String]        // 16x16 ASCII art, palette below
    let dexEntry: String
}

/// All original creature designs — no existing franchise characters.
enum CritterDex {
    /// Shared sprite palette. 'A' primary, 'B' shade, 'C' accent,
    /// 'W' white/eye, 'K' black outline, 'Y' highlight.
    static func palette(for type: CritterType) -> [Character: UInt32] {
        let base = type.color
        return [
            "A": base,
            "B": darken(base, 0.65),
            "C": lighten(base, 0.35),
            "W": 0xFFFFFF,
            "K": 0x101018,
            "Y": 0xFFE070,
            "R": 0xE04848,
            "G": 0x3A3A48,
        ]
    }

    static func darken(_ c: UInt32, _ f: Double) -> UInt32 {
        let r = UInt32(Double((c >> 16) & 0xFF) * f)
        let g = UInt32(Double((c >> 8) & 0xFF) * f)
        let b = UInt32(Double(c & 0xFF) * f)
        return (r << 16) | (g << 8) | b
    }

    static func lighten(_ c: UInt32, _ f: Double) -> UInt32 {
        let r = min(255, UInt32(Double((c >> 16) & 0xFF) + 255 * f))
        let g = min(255, UInt32(Double((c >> 8) & 0xFF) + 255 * f))
        let b = min(255, UInt32(Double(c & 0xFF) + 255 * f))
        return (r << 16) | (g << 8) | b
    }

    static let all: [Species] = [
        Species(
            id: 1, name: "SPROUTLE", type: .leaf,
            baseHP: 24, baseAttack: 9, baseDefense: 8, catchRate: 150,
            learnset: [(1, "TACKLE"), (1, "SEED SHOT"), (8, "VINE WHIP"), (16, "LEAF STORM")],
            evolvesAt: 14, evolvesInto: 2,
            sprite: [
                "....KKKK........",
                "...KCCCK........",
                "..KCCCCK.KKK....",
                "..KCCCKKCCCK....",
                "...KKAAAAAKK....",
                "..KAAAAAAAAAK...",
                ".KAAWKAAAKWAAK..",
                ".KAAAAAAAAAAAK..",
                ".KAABAAAAABAAK..",
                ".KAAABBBBBAAAK..",
                "..KAAAAAAAAAK...",
                "...KKAAAAAKK....",
                "....KAAAAK......",
                "...KBBKKBBK.....",
                "...KBBK.KBBK....",
                "....KK...KK....."
            ],
            dexEntry: "A SEEDLING CRITTER. IT NAPS IN SUNBEAMS TO GROW ITS LEAF."
        ),
        Species(
            id: 2, name: "BRAMBLOR", type: .leaf,
            baseHP: 38, baseAttack: 15, baseDefense: 14, catchRate: 60,
            learnset: [(1, "VINE WHIP"), (1, "SEED SHOT"), (18, "LEAF STORM"), (24, "BOULDER")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "..KKK.....KKK...",
                ".KCCCK...KCCCK..",
                ".KCCCCKKKCCCCK..",
                "..KCCCCCCCCCK...",
                "...KAAAAAAAK....",
                "..KAAAAAAAAAK...",
                ".KAAWKAAAKWAAK..",
                "KAAAAAAAAAAAAAK.",
                "KAABAAAAAAABAAK.",
                "KAAABBBBBBBAAAK.",
                "KAAAAAAAAAAAAAK.",
                ".KAAAAAAAAAAAK..",
                "..KKAAAAAAAKK...",
                "..KBBKKKKKBBK...",
                "..KBBK...KBBK...",
                "...KK.....KK...."
            ],
            dexEntry: "THORNS COVER ITS BACK. IT GUARDS QUIET GROVES FIERCELY."
        ),
        Species(
            id: 3, name: "EMBERKIT", type: .ember,
            baseHP: 22, baseAttack: 11, baseDefense: 7, catchRate: 150,
            learnset: [(1, "SCRATCH"), (1, "CINDER"), (9, "FLAME JAB"), (17, "BLAZE OUT")],
            evolvesAt: 15, evolvesInto: 4,
            sprite: [
                "...KK......KK...",
                "..KAAK....KAAK..",
                "..KAAAKKKKAAAK..",
                "...KAAAAAAAAK...",
                "..KAAAAAAAAAAK..",
                ".KAAWKAAAAKWAAK.",
                ".KAAAAAAAAAAAAK.",
                ".KAAAAKKKAAAAAK.",
                ".KAABAAAAABAAAK.",
                "..KAAAAAAAAAAK..",
                "...KAAAAAAAAK...",
                "..KYYKAAAKYYK...",
                ".KYYYKAAAKYYYK..",
                "..KYKKKKKKKYK...",
                "...K.KBBK..K....",
                ".....KKKK......."
            ],
            dexEntry: "ITS TAIL FLAME BRIGHTENS WHEN IT IS EXCITED OR ANGRY."
        ),
        Species(
            id: 4, name: "PYROCLAW", type: .ember,
            baseHP: 36, baseAttack: 18, baseDefense: 12, catchRate: 55,
            learnset: [(1, "FLAME JAB"), (1, "SCRATCH"), (19, "BLAZE OUT"), (26, "CYCLONE")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "..KK........KK..",
                ".KAAK......KAAK.",
                ".KAAAKKKKKKAAAK.",
                "..KAAAAAAAAAAK..",
                ".KAAAAAAAAAAAAK.",
                "KAAWKAAAAAAKWAAK",
                "KAAAAAAAAAAAAAAK",
                "KAAAAKRRRKAAAAAK",
                "KAABAAAAAAABAAAK",
                "KAAAAAAAAAAAAAAK",
                ".KAAAAAAAAAAAAK.",
                "..KYYKAAAAKYYK..",
                ".KYYYYKAAKYYYYK.",
                ".KYYYKKKKKKYYYK.",
                "..KKK.KBBK..KK..",
                "......KKKK......"
            ],
            dexEntry: "ITS CLAWS GLOW RED HOT. LEGEND SAYS IT CARVED THE CANYON."
        ),
        Species(
            id: 5, name: "PUDDLIN", type: .tide,
            baseHP: 25, baseAttack: 9, baseDefense: 9, catchRate: 150,
            learnset: [(1, "TACKLE"), (1, "BUBBLE"), (9, "SPLASH JET"), (17, "WAVE CRASH")],
            evolvesAt: 15, evolvesInto: 6,
            sprite: [
                ".....KKKK.......",
                "...KKCCCCKK.....",
                "..KCCCCCCCCK....",
                ".KCCAAAAAACCK...",
                ".KCAAAAAAAACK...",
                "KAAWKAAAAKWAAK..",
                "KAAAAAAAAAAAAK..",
                "KAAAAAKKKAAAAK..",
                "KAABAAAAAAABAK..",
                "KAAAAAAAAAAAAK..",
                ".KAAAAAAAAAAK...",
                "..KAAAAAAAAK....",
                "...KKAAAAKK.....",
                "..KCCKKKKCCK....",
                ".KCCCK..KCCCK...",
                "..KKK....KKK...."
            ],
            dexEntry: "A DROPLET CRITTER. IT LEAVES COOL PUDDLES WHEREVER IT SITS."
        ),
        Species(
            id: 6, name: "TORRENTAIL", type: .tide,
            baseHP: 40, baseAttack: 15, baseDefense: 16, catchRate: 55,
            learnset: [(1, "SPLASH JET"), (1, "BUBBLE"), (19, "WAVE CRASH"), (25, "THUNDERCLAP")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "....KKKKKK......",
                "..KKCCCCCCKK....",
                ".KCCCCCCCCCCK...",
                "KCCAAAAAAAACCK..",
                "KCAAAAAAAAAACK..",
                "KAWKAAAAAAKWAAK.",
                "KAAAAAAAAAAAAAK.",
                "KAAAAKKKKKAAAAK.",
                "KAABAAAAAAABAAK.",
                "KAAAAAAAAAAAAAK.",
                "KAAAAAAAAAAAAAK.",
                ".KAAAAAAAAAAAK..",
                "..KKAAAAAAAKKCK.",
                "..KCCKKKKKCCKCK.",
                ".KCCCK...KCCCCK.",
                "..KKK.....KKKK.."
            ],
            dexEntry: "ITS TAIL CHURNS WHIRLPOOLS. SAILORS CALL IT THE HARBOR GUARD."
        ),
        Species(
            id: 7, name: "ZAPWHISK", type: .spark,
            baseHP: 23, baseAttack: 12, baseDefense: 7, catchRate: 120,
            learnset: [(1, "TACKLE"), (1, "ZAP"), (12, "GUST"), (20, "THUNDERCLAP")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "..K..........K..",
                "..KK........KK..",
                "...KAK....KAK...",
                "...KAAKKKKAAK...",
                "..KAAAAAAAAAAK..",
                "..KAAAAAAAAAAK..",
                ".KAAWKAAAAKWAAK.",
                ".KAAAAAAAAAAAAK.",
                ".KAAAARRRAAAAAK.",
                ".KAABAAAAABAAAK.",
                "..KAAAAAAAAAAK..",
                "...KAAAAAAAAK...",
                "...KYKKKKKYKK...",
                "..KYYK...KYYK...",
                "...KK.....KK....",
                "................"
            ],
            dexEntry: "STATIC CLINGS TO ITS FUR. TOUCHING IT MAKES YOUR HAIR STAND UP."
        ),
        Species(
            id: 8, name: "PEBBLUG", type: .stone,
            baseHP: 30, baseAttack: 10, baseDefense: 16, catchRate: 130,
            learnset: [(1, "TACKLE"), (1, "ROCK TOSS"), (14, "BOULDER"), (22, "CINDER")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "................",
                "....KKKKKKK.....",
                "..KKBBBBBBBKK...",
                ".KBBBBBBBBBBBK..",
                "KBBAAAAAAAABBBK.",
                "KBAAAAAAAAAABBK.",
                "KAAWKAAAAKWAABK.",
                "KAAAAAAAAAAAABK.",
                "KAAAAKKKKAAAAAK.",
                "KAAAAAAAAAAAAAK.",
                "KBAAAAAAAAAAABK.",
                "KBBAAAAAAAAABBK.",
                ".KBBBBBBBBBBBK..",
                "..KKBBBBBBBKK...",
                "....KKKKKKK.....",
                "................"
            ],
            dexEntry: "A SLOW ROCK CRITTER. ITS SHELL SHRUGS OFF FALLING BOULDERS."
        ),
        Species(
            id: 9, name: "BREEZLET", type: .wind,
            baseHP: 24, baseAttack: 11, baseDefense: 8, catchRate: 130,
            learnset: [(1, "PECK"), (1, "GUST"), (13, "ZAP"), (21, "CYCLONE")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                ".......KK.......",
                "......KAAK......",
                ".....KAAAAK.....",
                "..KKKAAAAAAKKK..",
                ".KCCKAAAAAAKCCK.",
                "KCCCKAWKKWAKCCCK",
                "KCCCKAAAAAAKCCCK",
                ".KCCKAAYYAAKCCK.",
                "..KKKAAAAAAKKK..",
                ".....KAAAAK.....",
                ".....KAAAAK.....",
                "......KAAK......",
                "......KYYK......",
                ".....KYKKYK.....",
                "......K..K......",
                "................"
            ],
            dexEntry: "IT RIDES UPDRAFTS ALL DAY AND RARELY TOUCHES THE GROUND."
        ),
        Species(
            id: 10, name: "GLIMMOTH", type: .wind,
            baseHP: 28, baseAttack: 13, baseDefense: 10, catchRate: 90,
            learnset: [(1, "GUST"), (1, "PECK"), (16, "CYCLONE"), (24, "ZAP")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "..K..........K..",
                "..KK...KK...KK..",
                ".KCCKKKAAKKKCCK.",
                "KCCCCKAAAAKCCCCK",
                "KCCCCKAWWAKCCCCK",
                "KCCCCKAAAAKCCCCK",
                "KCCCCKAAAAKCCCCK",
                ".KCCKKAAAAKKCCK.",
                ".KCCCKAAAAKCCCK.",
                "KCCCCKAYYAKCCCCK",
                "KCCCCKAAAAKCCCCK",
                ".KCCCKAAAAKCCCK.",
                "..KCKKAAAAKKCK..",
                "...KKKAAAAKKK...",
                "......KKKK......",
                "................"
            ],
            dexEntry: "ITS WING DUST SPARKLES. IT IS DRAWN TO LANTERNS AT NIGHT."
        ),
        Species(
            id: 11, name: "MAGMOLE", type: .ember,
            baseHP: 32, baseAttack: 16, baseDefense: 11, catchRate: 70,
            learnset: [(1, "CINDER"), (1, "ROCK TOSS"), (18, "FLAME JAB"), (26, "BLAZE OUT")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "................",
                "...KKKKKKKK.....",
                "..KAAAAAAAAK....",
                ".KAAAAAAAAAAK...",
                "KAAWKAAAAKWAAK..",
                "KAAAAAAAAAAAAK..",
                "KAAAKRRRRKAAAK..",
                "KAABAAAAAABAAK..",
                "KAAAAAAAAAAAAK..",
                "KBAAAAAAAAAABK..",
                ".KBBAAAAAABBK...",
                "..KBBBBBBBBK....",
                "..KKBBKKBBKK....",
                ".KYYKK..KKYYK...",
                ".KYK......KYK...",
                "................"
            ],
            dexEntry: "IT TUNNELS THROUGH WARM ROCK. THE SOIL ABOVE IT STAYS TOASTY."
        ),
        Species(
            id: 12, name: "CRAGGON", type: .stone,
            baseHP: 44, baseAttack: 19, baseDefense: 20, catchRate: 35,
            learnset: [(1, "ROCK TOSS"), (1, "TACKLE"), (20, "BOULDER"), (28, "BLAZE OUT")],
            evolvesAt: nil, evolvesInto: nil,
            sprite: [
                "..KK......KK....",
                ".KBBK....KBBK...",
                ".KBBBKKKKBBBK...",
                "KBBBBBBBBBBBBK..",
                "KBAAAAAAAAAABK..",
                "KAAWKAAAAKWAABK.",
                "KAAAAAAAAAAAABK.",
                "KAAAKRRRRRKAAAK.",
                "KAABAAAAAAABAAK.",
                "KAAAAAAAAAAAAAK.",
                "KBAAAAAAAAAAABK.",
                "KBBBAAAAAAABBBK.",
                ".KBBBBBBBBBBBK..",
                "..KBBKKKKBBK....",
                ".KBBBK..KBBBK...",
                "..KKK....KKK...."
            ],
            dexEntry: "THE PEAK'S GUARDIAN. ITS ROAR STARTS SMALL ROCKSLIDES."
        ),
    ]

    static func species(_ id: Int) -> Species {
        all.first { $0.id == id } ?? all[0]
    }
}

// MARK: - Critter instance

final class Critter {
    let species: Species
    var nickname: String
    var level: Int
    var exp: Int
    var currentHP: Int
    var moves: [Move]
    var pp: [Int]

    init(speciesID: Int, level: Int) {
        let sp = CritterDex.species(speciesID)
        self.species = sp
        self.nickname = sp.name
        self.level = level
        self.exp = Critter.expForLevel(level)
        self.moves = []
        self.pp = []
        self.currentHP = 0
        relearnMoves()
        self.currentHP = maxHP
    }

    var maxHP: Int { species.baseHP + level * 2 + 5 }
    var attack: Int { species.baseAttack + level }
    var defense: Int { species.baseDefense + level }
    var isFainted: Bool { currentHP <= 0 }

    static func expForLevel(_ level: Int) -> Int { level * level * level / 2 }
    var expToNextLevel: Int { Critter.expForLevel(level + 1) - exp }

    /// Keeps the four most recent moves the species knows at this level.
    func relearnMoves() {
        let known = species.learnset.filter { $0.0 <= level }.map { $0.1 }
        var unique: [String] = []
        for m in known where !unique.contains(m) { unique.append(m) }
        let kept = Array(unique.suffix(4))
        moves = kept.map { MoveDex.get($0) }
        pp = moves.map { $0.maxPP }
    }

    func heal() {
        currentHP = maxHP
        pp = moves.map { $0.maxPP }
    }

    /// Adds exp and returns the number of levels gained.
    func gainExp(_ amount: Int) -> Int {
        exp += amount
        var gained = 0
        while level < 60 && exp >= Critter.expForLevel(level + 1) {
            level += 1
            gained += 1
            currentHP += 2
        }
        if gained > 0 {
            let hpBefore = currentHP
            relearnMoves()
            currentHP = min(hpBefore, maxHP)
        }
        return gained
    }

    /// Returns the evolved species id if this critter should evolve now.
    var pendingEvolution: Int? {
        guard let at = species.evolvesAt, let into = species.evolvesInto, level >= at else { return nil }
        return into
    }
}
