//
//  HapticManager.swift
//  NotSoFast
//
//  Manages haptic feedback generators as a shared resource.
//

import UIKit

/// Manages haptic feedback generators as a shared resource
final class HapticManager {
    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let mediumHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)
    
    func trigger(for level: SpeedHapticLevel) {
        switch level {
        case .none:
            break
        case .warning:
            lightHaptic.prepare()
            lightHaptic.impactOccurred()
        case .danger:
            mediumHaptic.prepare()
            mediumHaptic.impactOccurred()
        case .extreme:
            heavyHaptic.prepare()
            heavyHaptic.impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.heavyHaptic.impactOccurred()
            }
        }
    }
}
