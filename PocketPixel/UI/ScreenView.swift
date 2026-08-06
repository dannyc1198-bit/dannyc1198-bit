import SwiftUI

/// Renders the console framebuffer with crisp nearest-neighbor scaling.
struct ScreenView: View {
    let frame: CGImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.05, green: 0.09, blue: 0.05))
            if let frame {
                Image(decorative: frame, scale: 1)
                    .interpolation(.none)
                    .resizable()
                    .aspectRatio(CGFloat(Screen.width) / CGFloat(Screen.height), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .padding(8)
            } else {
                Text("INSERT CARTRIDGE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.green.opacity(0.5))
            }
        }
        .aspectRatio(CGFloat(Screen.width) / CGFloat(Screen.height), contentMode: .fit)
    }
}
