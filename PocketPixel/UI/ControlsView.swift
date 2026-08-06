import SwiftUI
import UIKit

/// A button that reports press/release to the console (no tap delay).
struct HoldButtonModifier: ViewModifier {
    @EnvironmentObject var console: ConsoleCore
    let button: ConsoleButton
    @State private var isDown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isDown ? 0.92 : 1.0)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isDown {
                            isDown = true
                            console.setButton(button, pressed: true)
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                    .onEnded { _ in
                        isDown = false
                        console.setButton(button, pressed: false)
                    }
            )
    }
}

struct DPadView: View {
    @EnvironmentObject var console: ConsoleCore
    private let size: CGFloat = 148
    @State private var activeDirections: Set<ConsoleButton> = []

    var body: some View {
        ZStack {
            // Cross shape
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.13, green: 0.13, blue: 0.15))
                .frame(width: size, height: size / 3)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.13, green: 0.13, blue: 0.15))
                .frame(width: size / 3, height: size)
            Circle()
                .fill(Color.black.opacity(0.25))
                .frame(width: size / 4.5, height: size / 4.5)

            arrow("chevron.up", x: 0, y: -size * 0.36)
            arrow("chevron.down", x: 0, y: size * 0.36)
            arrow("chevron.left", x: -size * 0.36, y: 0)
            arrow("chevron.right", x: size * 0.36, y: 0)
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    updateDirections(location: value.location)
                }
                .onEnded { _ in
                    releaseAll()
                }
        )
    }

    private func arrow(_ name: String, x: CGFloat, y: CGFloat) -> some View {
        Image(systemName: name)
            .font(.system(size: 16, weight: .black))
            .foregroundColor(.white.opacity(0.35))
            .offset(x: x, y: y)
    }

    /// Maps touch position to up to two directions (allows diagonals) so the
    /// whole pad works as one sliding surface.
    private func updateDirections(location: CGPoint) {
        let cx = location.x - size / 2
        let cy = location.y - size / 2
        var next: Set<ConsoleButton> = []
        let deadZone = size / 9
        if cx < -deadZone { next.insert(.left) }
        if cx > deadZone { next.insert(.right) }
        if cy < -deadZone { next.insert(.up) }
        if cy > deadZone { next.insert(.down) }

        if next != activeDirections {
            for b in activeDirections.subtracting(next) { console.setButton(b, pressed: false) }
            for b in next.subtracting(activeDirections) { console.setButton(b, pressed: true) }
            if !next.isEmpty {
                UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.6)
            }
            activeDirections = next
        }
    }

    private func releaseAll() {
        for b in activeDirections { console.setButton(b, pressed: false) }
        activeDirections = []
    }
}

struct ABButtonsView: View {
    var body: some View {
        HStack(spacing: 16) {
            roundButton("B", .b)
                .offset(y: 18)
            roundButton("A", .a)
                .offset(y: -18)
        }
    }

    private func roundButton(_ label: String, _ button: ConsoleButton) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(colors: [Color(red: 0.75, green: 0.15, blue: 0.30),
                                            Color(red: 0.55, green: 0.08, blue: 0.20)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .frame(width: 62, height: 62)
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            Text(label)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
        }
        .modifier(HoldButtonModifier(button: button))
    }
}

struct PillButton: View {
    let label: String
    let button: ConsoleButton

    var body: some View {
        VStack(spacing: 4) {
            Capsule()
                .fill(Color(red: 0.35, green: 0.35, blue: 0.40))
                .frame(width: 52, height: 16)
                .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                .modifier(HoldButtonModifier(button: button))
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
    }
}
