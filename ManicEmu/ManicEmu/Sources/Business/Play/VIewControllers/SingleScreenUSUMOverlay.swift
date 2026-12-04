//
//  SingleScreenUSUMOverlay.swift
//  ManicEmu
//
//  Stage 1 — Single-screen Pokemon Ultra Sun overlay (USUM).
//  Translucent battle dock + top-right pill mounted over the game view
//  inside PlayViewController. No memory polling, no RAM offsets.
//
//  Verified symbols (from real Swift callers, not guessed):
//  - ExternalGameControllerManager.shared.connectedControllers:
//    ControllersSettingView.swift, GameListLandscapeView.swift,
//    LandscapeStatusView.swift.
//  - Notifications .externalGameControllerDidConnect /
//    .externalGameControllerDidDisconnect:
//    GameListLandscapeView.swift, ControllersSettingView.swift.
//    (Zero GCController hits in Swift; the manager is the detection path.)
//  - SwiftUI is already linked by this target (CheersView.swift,
//    DropGlowEffectView.swift import SwiftUI).
//
//  Behaviour: when an external controller (e.g. GameSir X5) is connected,
//  the virtual buttons hide and the physical controller takes over.
//  When it disconnects, the overlay comes back.
//

import SwiftUI
import Combine

final class USUMOverlayState: ObservableObject {
    @Published var isBattleDockExpanded: Bool = false
    @Published var isShowingMoves: Bool = false
    @Published var hasExternalController: Bool = !ExternalGameControllerManager.shared.connectedControllers.isEmpty

    private var cancellables = Set<AnyCancellable>()

    init() {
        NotificationCenter.default.publisher(for: .externalGameControllerDidConnect)
            .merge(with: NotificationCenter.default.publisher(for: .externalGameControllerDidDisconnect))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.hasExternalController = !ExternalGameControllerManager.shared.connectedControllers.isEmpty
            }
            .store(in: &cancellables)
    }
}

struct SingleScreenUSUMOverlay: View {
    @StateObject private var state = USUMOverlayState()

    var body: some View {
        // Auto-hide every virtual button while a physical controller
        // (e.g. GameSir X5) is connected; it all comes back on disconnect.
        if !state.hasExternalController {
            ZStack {
                // Top-right compact pill: Swap Screen + Battle Dock toggle.
                VStack {
                    HStack {
                        Spacer()
                        HStack(spacing: 8) {
                            Button {
                                USUMInputMacroBridge.shared.trigger(.screenSwap)
                            } label: {
                                Image(systemName: "rectangle.2.swap")
                                    .font(.system(size: 13, weight: .semibold))
                                    .padding(8)
                                    .background(.ultraThinMaterial, in: Circle())
                            }

                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    state.isBattleDockExpanded.toggle()
                                    if !state.isBattleDockExpanded {
                                        state.isShowingMoves = false
                                    }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: state.isBattleDockExpanded ? "xmark" : "flame.fill")
                                    Text(state.isBattleDockExpanded ? "Hide" : "Battle")
                                        .font(.caption.bold())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(.ultraThinMaterial, in: Capsule())
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(.top, 12)
                        .padding(.trailing, 16)
                    }
                    Spacer()
                }

                // Bottom translucent battle dock.
                if state.isBattleDockExpanded {
                    VStack {
                        Spacer()
                        if state.isShowingMoves {
                            moveGrid
                        } else {
                            mainCommandBar
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .allowsHitTesting(true)
        }
    }

    private var mainCommandBar: some View {
        HStack(spacing: 10) {
            dockButton(title: "FIGHT", tint: .red) {
                USUMInputMacroBridge.shared.trigger(.fightMenu)
                withAnimation(.easeInOut(duration: 0.18)) {
                    state.isShowingMoves = true
                }
            }
            dockButton(title: "BAG", tint: .orange) {
                USUMInputMacroBridge.shared.trigger(.bagMenu)
            }
            dockButton(title: "POKÉMON", tint: .green) {
                USUMInputMacroBridge.shared.trigger(.partyMenu)
            }
            dockButton(title: "RUN", tint: .blue) {
                USUMInputMacroBridge.shared.trigger(.runAction)
            }
        }
    }

    private var moveGrid: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                dockButton(title: "MOVE 1", tint: .white.opacity(0.25)) {
                    USUMInputMacroBridge.shared.trigger(.move(1))
                    state.isShowingMoves = false
                }
                dockButton(title: "MOVE 2", tint: .white.opacity(0.25)) {
                    USUMInputMacroBridge.shared.trigger(.move(2))
                    state.isShowingMoves = false
                }
            }
            HStack(spacing: 8) {
                dockButton(title: "MOVE 3", tint: .white.opacity(0.25)) {
                    USUMInputMacroBridge.shared.trigger(.move(3))
                    state.isShowingMoves = false
                }
                dockButton(title: "MOVE 4", tint: .white.opacity(0.25)) {
                    USUMInputMacroBridge.shared.trigger(.move(4))
                    state.isShowingMoves = false
                }
                Button {
                    USUMInputMacroBridge.shared.trigger(.back)
                    withAnimation { state.isShowingMoves = false }
                } label: {
                    Text("BACK")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 68, height: 42)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private func dockButton(title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(tint.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.white.opacity(0.25), lineWidth: 1)
                )
        }
    }
}
