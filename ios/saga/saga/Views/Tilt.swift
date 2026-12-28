//
//  Tilt.swift
//  saga
//

import CoreMotion
import Foundation

/// L'inclinaison du téléphone, en degrés de rotation pour un reflet. Zéro quand on le tient droit devant soi.
@Observable
final class Tilt {
    private(set) var degrees = 0.0

    // Apple demande un seul gestionnaire par app.
    private static let motion = CMMotionManager()

    /// Suit l'inclinaison jusqu'à l'annulation de la tâche.
    func follow() async {
        let motion = Self.motion
        motion.deviceMotionUpdateInterval = 1 / 30
        defer { motion.stopDeviceMotionUpdates() }

        while !Task.isCancelled {
            // Vérifié à chaque tour : d'une fiche à l'autre, celle qu'on quitte arrête le capteur après l'arrivée de la suivante.
            if motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive {
                motion.startDeviceMotionUpdates()
            }
            // Sous un demi-degré, rien ne se verrait : un téléphone immobile ne redessine rien.
            if let target = target(from: motion), abs(target - degrees) > 0.5 {
                // Un pas partiel à chaque lecture : le reflet glisse au lieu de trembler.
                degrees += (target - degrees) * 0.15
            }
            try? await Task.sleep(for: .milliseconds(33))
        }
    }

    private func target(from motion: CMMotionManager) -> Double? {
        // Sans capteur, comme dans le simulateur, rien ne bouge.
        guard let gravity = motion.deviceMotion?.gravity else { return nil }
        // On tient un téléphone un peu penché vers l'arrière : y vaut alors environ -0,7.
        return gravity.x * 80 + (gravity.y + 0.7) * 60
    }
}
