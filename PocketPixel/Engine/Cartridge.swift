import Foundation

/// A game "cartridge" for the PocketPixel console. Each game implements a
/// fixed-timestep update and draws into the shared framebuffer at 60fps.
protocol Cartridge: AnyObject {
    var title: String { get }
    var subtitle: String { get }
    /// Cartridge label tint shown in the game picker, 0xRRGGBB.
    var labelColor: UInt32 { get }

    func reset()
    func update(input: InputState)
    func draw(on screen: Screen)
}
