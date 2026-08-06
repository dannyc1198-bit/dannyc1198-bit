import SwiftUI

/// The handheld console body: screen bezel on top, controls below,
/// styled after classic late-90s color handhelds (original design).
struct ConsoleShellView: View {
    @EnvironmentObject var console: ConsoleCore
    @Environment(\.scenePhase) private var scenePhase
    @State private var showCartridgePicker = false

    private let shellColor = Color(red: 0.29, green: 0.20, blue: 0.55)
    private let shellDark = Color(red: 0.20, green: 0.13, blue: 0.40)

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                bezel
                    .frame(height: geo.size.height * 0.46)
                controls
                    .frame(maxHeight: .infinity)
            }
            .background(
                LinearGradient(colors: [shellColor, shellDark],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
        }
        .onAppear { console.powerOn() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { console.powerOn() } else { console.powerOff() }
        }
        .sheet(isPresented: $showCartridgePicker) {
            CartridgePickerView()
                .environmentObject(console)
        }
    }

    private var bezel: some View {
        VStack(spacing: 6) {
            HStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: 8, height: 8)
                    .shadow(color: .red, radius: 3)
                Text("POWER")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                Text("POCKETPIXEL COLOR")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .italic()
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)

            ScreenView(frame: console.frame)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.16))
                .padding(6)
        )
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                DPadView()
                Spacer()
                ABButtonsView()
            }
            .padding(.horizontal, 26)
            .padding(.top, 18)

            HStack(spacing: 22) {
                PillButton(label: "SELECT", button: .select)
                PillButton(label: "START", button: .start)
            }

            Button {
                showCartridgePicker = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .bold))
                    Text("SWITCH GAME")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                }
                .foregroundColor(.white.opacity(0.9))
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.14)))
            }
            .padding(.bottom, 8)
        }
    }
}

/// Picker sheet styled like a shelf of cartridges.
struct CartridgePickerView: View {
    @EnvironmentObject var console: ConsoleCore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(0..<console.cartridges.count, id: \.self) { i in
                let cart = console.cartridges[i]
                Button {
                    console.insertCartridge(at: i)
                    dismiss()
                } label: {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color(rgb: cart.labelColor))
                            .frame(width: 44, height: 50)
                            .overlay(
                                VStack(spacing: 3) {
                                    RoundedRectangle(cornerRadius: 1)
                                        .fill(Color.black.opacity(0.25))
                                        .frame(height: 6)
                                        .padding(.horizontal, 6)
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color.white.opacity(0.85))
                                        .frame(height: 24)
                                        .padding(.horizontal, 5)
                                }
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cart.title)
                                .font(.system(.headline, design: .rounded))
                            Text(cart.subtitle)
                                .font(.system(.caption, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if i == console.cartridgeIndex {
                            Image(systemName: "play.fill")
                                .foregroundColor(.green)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .foregroundColor(.primary)
            }
            .navigationTitle("Cartridges")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

extension Color {
    init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255.0,
            green: Double((rgb >> 8) & 0xFF) / 255.0,
            blue: Double(rgb & 0xFF) / 255.0
        )
    }
}
