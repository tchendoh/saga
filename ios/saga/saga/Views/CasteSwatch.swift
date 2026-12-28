//
//  CasteSwatch.swift
//  saga
//

import SwiftUI

/// La couleur d'une caste en petit. Une caste nommée d'après un métal a un reflet, les autres sont mates.
struct CasteSwatch: View {
    let color: SagaContent.SheetColor?

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(casteFill(color))
            .frame(width: 16, height: 16)
            .accessibilityLabel(color?.name ?? "")
            .accessibilityHidden(color == nil)
    }
}

private func casteFill(_ color: SagaContent.SheetColor?) -> AnyShapeStyle {
    let base = Color(of: color)
    guard color?.finish?.isMetal == true else { return AnyShapeStyle(base) }
    // Le reflet : une bande presque blanche en travers du métal.
    return AnyShapeStyle(LinearGradient(
        stops: [
            .init(color: base.mix(with: .white, by: 0.4), location: 0),
            .init(color: base, location: 0.38),
            .init(color: base.mix(with: .white, by: 0.7), location: 0.52),
            .init(color: base.mix(with: .black, by: 0.12), location: 0.72),
            .init(color: base.mix(with: .white, by: 0.2), location: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    ))
}

nonisolated extension Color {
    /// Gris si la saga ne déclare pas cette couleur.
    init(of color: SagaContent.SheetColor?) {
        self = color.flatMap { Color(hex: $0.hex) } ?? .gray
    }

    /// « #d4a72c », tel qu'écrit dans le fichier de la saga.
    init?(hex: String) {
        guard hex.count == 7, hex.first == "#", let value = Int(hex.dropFirst(), radix: 16) else { return nil }
        self.init(
            red: Double(value >> 16 & 0xFF) / 255,
            green: Double(value >> 8 & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
