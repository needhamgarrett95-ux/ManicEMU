//
//  USUMInputMacroBridge.swift
//  ManicEmu
//
//  Stage 1 — Single-screen Pokemon Ultra Sun overlay (USUM).
//  Sends deterministic D-pad + face-button sequences to the running 3DS
//  core through the same LibretroCore path Manic's own skin buttons use
//  (AzaharEmulatorBridge.activateInput / PlayViewController).
//
//  Verified symbols (from real Swift callers, not guessed):
//  - LibretroButton cases .up/.down/.left/.right/.A/.B:
//    ThreeDS.swift AzaharEmulatorBridge.gameInputToCoreInput -> LibretroButton?
//  - LibretroButton case .R3:
//    PlayViewController.swift press(.R3, playerIndex: 0) / release(.R3, ...)
//  - Call pattern LibretroCore.sharedInstance().press(_:playerIndex:) /
//    .release(_:playerIndex:): PlayViewController.swift, ThreeDS.swift.
//  - Tap timing follows Manic's own convention (press, ~0.1s, release);
//    here 65ms hold + 50ms gap (~4 frames hold, ~3 frames gap at 60Hz).
//
//  No memory polling, no RAM offsets, no guest-memory reads in Stage 1.
//

import Foundation

@MainActor
final class USUMInputMacroBridge {
    static let shared = USUMInputMacroBridge()
    private var isExecuting = false

    private init() {}

    enum BattleAction {
        case fightMenu
        case bagMenu
        case partyMenu
        case runAction
        case move(Int) // 1...4
        case screenSwap
        case back
    }

    func trigger(_ action: BattleAction) {
        guard !isExecuting else { return }
        isExecuting = true

        Task {
            defer { isExecuting = false }
            switch action {
            case .fightMenu:
                // Homing to top-left of the USUM 2x2 battle grid, then A.
                await tap(.up)
                await tap(.left)
                await tap(.A)

            case .bagMenu:
                // Homing to bottom-left of the USUM 2x2 battle grid, then A.
                await tap(.down)
                await tap(.left)
                await tap(.A)

            case .partyMenu:
                // Homing to bottom-right of the USUM 2x2 battle grid, then A.
                await tap(.down)
                await tap(.right)
                await tap(.A)

            case .runAction:
                await tap(.down)
                await tap(.right)
                await tap(.down)
                await tap(.A)

            case .move(let slot):
                // Inside the Fight 2x2 move list: 1=TL, 2=TR, 3=BL, 4=BR.
                switch slot {
                case 1:
                    await tap(.up)
                    await tap(.left)
                    await tap(.A)
                case 2:
                    await tap(.up)
                    await tap(.right)
                    await tap(.A)
                case 3:
                    await tap(.down)
                    await tap(.left)
                    await tap(.A)
                case 4:
                    await tap(.down)
                    await tap(.right)
                    await tap(.A)
                default:
                    break
                }

            case .screenSwap:
                await tap(.R3)

            case .back:
                await tap(.B)
            }
        }
    }

    private func tap(_ button: LibretroButton) async {
        LibretroCore.sharedInstance().press(button, playerIndex: 0)
        try? await Task.sleep(nanoseconds: 65_000_000) // ~4 frames at 60Hz
        LibretroCore.sharedInstance().release(button, playerIndex: 0)
        try? await Task.sleep(nanoseconds: 50_000_000) // ~3 frames gap
    }
}
