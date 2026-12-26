//
//  CasteTag.swift
//  saga
//

import SwiftUI

/// La couleur d'une caste. Une caste nommée d'après un métal a un reflet, les autres sont mates.
struct CasteTag: View {
    let name: String
    /// Nil si la saga ne déclare pas cette couleur : la pastille est alors grise.
    let color: SagaContent.SheetColor?

    var body: some View {
        let base = Color(of: color)
        TagLabel(name)
            .fontWeight(.semibold)
            // Tiré de la couleur elle-même, donc lisible en mode clair comme en mode sombre.
            .foregroundStyle(base.mix(with: .black, by: 0.82))
            .background(casteFill(color), in: TagLabel.shape)
            .overlay {
                if color?.metallic == true {
                    TagLabel.shape.strokeBorder(base, lineWidth: 2)
                }
            }
    }
}

/// La couleur d'une caste en petit, pour une liste où la pastille se répèterait à chaque ligne.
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
    guard color?.metallic == true else { return AnyShapeStyle(base) }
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

/// Le texte d'une pastille, avec ses marges.
struct TagLabel: View {
    static let shape = RoundedRectangle(cornerRadius: 8)

    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
    }
}

nonisolated private extension Color {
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

#Preview {
    VStack(alignment: .leading) {
        CasteTag(name: "Gold", color: .init(name: "Gold", hex: "#d4a72c", metallic: true))
        CasteTag(name: "Silver", color: .init(name: "Silver", hex: "#c9d1d9", metallic: true))
        CasteTag(name: "Copper", color: .init(name: "Copper", hex: "#c07a45", metallic: true))
        CasteTag(name: "Red", color: .init(name: "Red", hex: "#e5534b", metallic: nil))
    }
}
