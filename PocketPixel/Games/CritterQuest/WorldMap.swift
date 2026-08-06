import Foundation

/// Tile legend:
///   `.` path   `,` grass   `~` tall grass (encounters)   `#` tree
///   `w` water  `M` mountain/rock  `B` building wall  `R` roof
///   `D` door (warp)  `S` sign  `F` flower  `-` fence  `=` bridge
struct WorldMap {
    let name: String
    let rows: [[Character]]
    let width: Int
    let height: Int
    /// Wild encounter table: (speciesID, minLevel, maxLevel, weight)
    let encounters: [(Int, Int, Int, Int)]
    let warps: [Warp]
    let npcs: [NPC]

    struct Warp {
        let x: Int, y: Int
        let destMap: Int
        let destX: Int, destY: Int
        /// If true, entering fully restores the party (healing center).
        let heals: Bool
    }

    struct NPC {
        let x: Int, y: Int
        let sprite: NPCSprite
        let lines: [String]
        /// Non-nil for trainers: (speciesID, level) roster.
        let team: [(Int, Int)]?
        let name: String
        /// One-time reward granted after first talk/defeat.
        let givesOrbs: Int
    }

    enum NPCSprite { case villager, elder, trainer, nurse, rival }

    func tile(_ x: Int, _ y: Int) -> Character {
        guard y >= 0, y < height, x >= 0, x < rows[y].count else { return "#" }
        return rows[y][x]
    }

    func isSolid(_ x: Int, _ y: Int) -> Bool {
        switch tile(x, y) {
        case ".", ",", "~", "F", "=", "D": return false
        default: return true
        }
    }

    func isTallGrass(_ x: Int, _ y: Int) -> Bool { tile(x, y) == "~" }

    func warp(at x: Int, _ y: Int) -> Warp? {
        warps.first { $0.x == x && $0.y == y }
    }

    func npc(at x: Int, _ y: Int) -> NPC? {
        npcs.first { $0.x == x && $0.y == y }
    }
}

enum WorldData {
    static let maps: [WorldMap] = [willowTown, meadowRoute, stoneAscent]

    // MARK: - Map 0: Willow Town
    static let willowTown: WorldMap = {
        let art = [
            "####################",
            "####################",
            "##,,,,,,,,,,,,,,,###",
            "##,RRRR,,,,,RRRR,,##",
            "##,RRRR,,,,,RRRR,,##",
            "##,BBDB,,S,,BBDB,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,FF,,,,,,,,FF,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,,,,RRRRRR,,,,,##",
            "##,,,,,RRRRRR,,,,,##",
            "##,,,,,BBBDBB,,,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##wwww,,,,,,,,wwww##",
            "##wwww,,,,,,,,wwww##",
            "#########..#########",
        ].map { Array($0) }
        return WorldMap(
            name: "WILLOW TOWN",
            rows: art,
            width: 20,
            height: art.count,
            encounters: [],
            warps: [
                // Healing center door
                WorldMap.Warp(x: 10, y: 11, destMap: 0, destX: 10, destY: 12, heals: true),
                // South exit to route
                WorldMap.Warp(x: 9, y: 17, destMap: 1, destX: 9, destY: 1, heals: false),
                WorldMap.Warp(x: 10, y: 17, destMap: 1, destX: 10, destY: 1, heals: false),
            ],
            npcs: [
                WorldMap.NPC(
                    x: 9, y: 5, sprite: .elder,
                    lines: ["WELCOME TO WILLOW TOWN!",
                            "SIGN: THE MEADOW ROUTE LIES SOUTH.",
                            "TALL GRASS HIDES WILD CRITTERS."],
                    team: nil, name: "SIGN", givesOrbs: 0
                ),
                WorldMap.NPC(
                    x: 5, y: 7, sprite: .villager,
                    lines: ["MY SPROUTLE LOVES THE SUN.",
                            "PRESS A NEAR GRASS TO SEARCH,",
                            "OR JUST WALK AND SEE WHO APPEARS!"],
                    team: nil, name: "VILLAGER", givesOrbs: 0
                ),
                WorldMap.NPC(
                    x: 14, y: 7, sprite: .villager,
                    lines: ["TAKE THESE ORBS, TRAVELER.",
                            "WEAKEN A CRITTER FIRST,",
                            "THEN THROW AN ORB TO CATCH IT."],
                    team: nil, name: "GRANNY OAK", givesOrbs: 8
                ),
                // Stands beside the healing-center door, not on its warp tile.
                WorldMap.NPC(
                    x: 12, y: 12, sprite: .nurse,
                    lines: ["YOUR TEAM IS FULLY HEALED!",
                            "COME BACK ANY TIME."],
                    team: nil, name: "NURSE PIP", givesOrbs: 0
                ),
            ]
        )
    }()

    // MARK: - Map 1: Meadow Route
    static let meadowRoute: WorldMap = {
        let art = [
            "#########..#########",
            "#######,,,,,,,######",
            "#####,,,,,,,,,,,####",
            "####,,~~~~,,,,,,,###",
            "###,,,~~~~~~,,,,,,##",
            "###,,,,~~~~,,--,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,--,,,,,,,,,,,,##",
            "##,,,,,,,~~~~~,,,,##",
            "##,,,,,,~~~~~~~,,,##",
            "##,F,,,,,~~~~~,,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##www==www,,,,,,,,##",
            "##www==www,,~~~,,,##",
            "##,,,==,,,,,~~~,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "##,,,,,,,,,,,,,,,,##",
            "#########..#########",
        ].map { Array($0) }
        return WorldMap(
            name: "MEADOW ROUTE",
            rows: art,
            width: 20,
            height: art.count,
            encounters: [
                (1, 3, 6, 25),   // SPROUTLE
                (5, 3, 6, 25),   // PUDDLIN
                (3, 3, 6, 20),   // EMBERKIT
                (9, 4, 7, 15),   // BREEZLET
                (7, 4, 7, 10),   // ZAPWHISK
                (8, 5, 8, 5),    // PEBBLUG
            ],
            warps: [
                WorldMap.Warp(x: 9, y: 0, destMap: 0, destX: 9, destY: 16, heals: false),
                WorldMap.Warp(x: 10, y: 0, destMap: 0, destX: 10, destY: 16, heals: false),
                WorldMap.Warp(x: 9, y: 17, destMap: 2, destX: 9, destY: 1, heals: false),
                WorldMap.Warp(x: 10, y: 17, destMap: 2, destX: 10, destY: 1, heals: false),
            ],
            npcs: [
                WorldMap.NPC(
                    x: 6, y: 6, sprite: .trainer,
                    lines: ["HEY! MY CRITTERS WANT A MATCH!"],
                    team: [(1, 6), (9, 6)], name: "SCOUT REN", givesOrbs: 4
                ),
                WorldMap.NPC(
                    x: 15, y: 11, sprite: .trainer,
                    lines: ["THE PEAK IS ROUGH. PROVE YOURSELF HERE!"],
                    team: [(5, 7), (3, 7)], name: "HIKER MOSS", givesOrbs: 4
                ),
                WorldMap.NPC(
                    x: 4, y: 15, sprite: .villager,
                    lines: ["TYPES MATTER A LOT.",
                            "LEAF BEATS TIDE AND STONE.",
                            "EMBER BEATS LEAF AND WIND."],
                    team: nil, name: "HIKER", givesOrbs: 0
                ),
            ]
        )
    }()

    // MARK: - Map 2: Stone Ascent
    static let stoneAscent: WorldMap = {
        let art = [
            "#########..#########",
            "#####MMM,,,,MMM#####",
            "####MM,,,,,,,,MM####",
            "###MM,,~~~~~~,,MM###",
            "###M,,,~~~~~~,,,M###",
            "##MM,,,,~~~~,,,,MM##",
            "##M,,,,,,,,,,,,,,M##",
            "##,,,,MM,,,,MM,,,,##",
            "##,,,MM,,,,,,MM,,,##",
            "##,,,,,,~~~~,,,,,,##",
            "##,,,,,~~~~~~,,,,,##",
            "##,,MM,,~~~~,,,MM,##",
            "##,MM,,,,,,,,,,,MM##",
            "##,,,,,,,,,,,,,,,,##",
            "##MM,,,,,,,,,,,,MM##",
            "###MM,,,,F,,,,,MM###",
            "####MMM,,,,,,MMM####",
            "#####MMMMMMMMMM#####",
        ].map { Array($0) }
        return WorldMap(
            name: "STONE ASCENT",
            rows: art,
            width: 20,
            height: art.count,
            encounters: [
                (8, 8, 12, 25),   // PEBBLUG
                (11, 8, 12, 20),  // MAGMOLE
                (10, 8, 12, 20),  // GLIMMOTH
                (7, 9, 13, 15),   // ZAPWHISK
                (2, 10, 14, 10),  // BRAMBLOR
                (12, 12, 15, 10), // CRAGGON
            ],
            warps: [
                WorldMap.Warp(x: 9, y: 0, destMap: 1, destX: 9, destY: 16, heals: false),
                WorldMap.Warp(x: 10, y: 0, destMap: 1, destX: 10, destY: 16, heals: false),
            ],
            npcs: [
                WorldMap.NPC(
                    x: 9, y: 13, sprite: .rival,
                    lines: ["SO YOU MADE IT UP HERE.",
                            "THE SUMMIT CHAMPION AWAITS!"],
                    team: [(6, 14), (4, 14), (12, 16)], name: "CHAMPION VERA", givesOrbs: 10
                ),
                WorldMap.NPC(
                    x: 5, y: 6, sprite: .trainer,
                    lines: ["ROCKS ARE MY LIFE!"],
                    team: [(8, 11), (11, 11)], name: "MINER GRIT", givesOrbs: 5
                ),
                WorldMap.NPC(
                    x: 15, y: 9, sprite: .villager,
                    lines: ["REST UP IN TOWN BEFORE THE SUMMIT.",
                            "THE CHAMPION IS NO PUSHOVER."],
                    team: nil, name: "CLIMBER", givesOrbs: 3
                ),
            ]
        )
    }()
}
