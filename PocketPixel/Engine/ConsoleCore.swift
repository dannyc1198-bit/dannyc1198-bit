import Foundation
import CoreGraphics
import QuartzCore

/// The console runtime: owns the framebuffer, drives the 60Hz game loop via
/// CADisplayLink, and lets the shell swap cartridges.
final class ConsoleCore: ObservableObject {
    @Published var frame: CGImage?
    @Published var cartridgeIndex: Int = 0

    let cartridges: [Cartridge]
    private let screen = Screen()
    private var displayLink: CADisplayLink?
    private var heldButtons: Set<ConsoleButton> = []
    private var previousButtons: Set<ConsoleButton> = []

    var currentCartridge: Cartridge { cartridges[cartridgeIndex] }

    init(cartridges: [Cartridge]) {
        self.cartridges = cartridges
        cartridges.forEach { $0.reset() }
    }

    func powerOn() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func powerOff() {
        displayLink?.invalidate()
        displayLink = nil
    }

    func insertCartridge(at index: Int) {
        guard index >= 0, index < cartridges.count else { return }
        cartridgeIndex = index
        cartridges[index].reset()
    }

    func setButton(_ button: ConsoleButton, pressed: Bool) {
        if pressed { heldButtons.insert(button) } else { heldButtons.remove(button) }
    }

    @objc private func tick() {
        let input = InputState(held: heldButtons, previous: previousButtons)
        previousButtons = heldButtons

        let cart = currentCartridge
        cart.update(input: input)
        cart.draw(on: screen)
        frame = screen.makeImage()
    }
}
