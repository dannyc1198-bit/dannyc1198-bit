import Foundation

enum ConsoleButton: CaseIterable {
    case up, down, left, right, a, b, start, select
}

/// Input snapshot handed to the running cartridge each frame.
/// `pressed` is the current held state; `justPressed` is edge-triggered.
struct InputState {
    var held: Set<ConsoleButton> = []
    var previous: Set<ConsoleButton> = []

    func pressed(_ b: ConsoleButton) -> Bool { held.contains(b) }
    func justPressed(_ b: ConsoleButton) -> Bool { held.contains(b) && !previous.contains(b) }
}
