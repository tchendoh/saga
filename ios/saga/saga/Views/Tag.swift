//
//  Tag.swift
//  saga
//

import SwiftUI

/// L'étiquette de l'app : un mot dans un petit rectangle. Caste, mort, narration : toutes pareilles.
struct Tag: View {
    let text: String
    /// Sans couleur, l'étiquette est neutre. La couleur est réservée aux castes.
    var color: Color?

    @Environment(\.tagStyle) private var style

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6)
        let label = Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .fixedSize()

        switch (style, color) {
        case (.tinted, _):
            label
                .foregroundStyle(color?.legible ?? AnyShapeStyle(.secondary))
                .background((color ?? .gray).opacity(0.12), in: shape)
                .overlay { shape.strokeBorder((color ?? .gray).opacity(0.5)) }
        case (.solid, let color?):
            label
                .foregroundStyle(color.mix(with: .black, by: 0.85))
                .background(color, in: shape)
        case (.solid, nil):
            label
                .foregroundStyle(.secondary)
                .overlay { shape.strokeBorder(.gray.opacity(0.5)) }
        case (.glass, let color?):
            label
                .foregroundStyle(color.mix(with: .black, by: 0.85))
                .glassEffect(.regular.tint(color), in: shape)
        case (.glass, nil):
            label.glassEffect(.regular, in: shape)
        }
    }
}

/// À l'essai dans `StyleLabView`. Une fois le style choisi, retirer les autres et ce réglage.
enum TagStyle: String, CaseIterable, Identifiable {
    case tinted = "Fond léger"
    case solid = "Caste pleine"
    case glass = "Verre"

    var id: Self { self }
}

extension EnvironmentValues {
    @Entry var tagStyle = TagStyle.tinted
}

/// Les étiquettes d'un personnage qui ne sont pas sa caste.
struct StatusTags: View {
    let character: KnownCharacter

    static func isEmpty(for character: KnownCharacter) -> Bool {
        character.sheet.death == nil && !character.sheet.isNarrator
    }

    var body: some View {
        HStack(spacing: 6) {
            if character.sheet.isNarrator { Tag(text: SheetLabels.narrator(gender: character.gender)) }
            if character.sheet.death != nil { Tag(text: SheetLabels.dead(gender: character.gender)) }
        }
    }
}

extension Color {
    /// La même teinte, foncée en mode clair et pâlie en mode sombre, pour écrire avec.
    var legible: AnyShapeStyle { AnyShapeStyle(LegibleStyle(color: self)) }
}

private struct LegibleStyle: ShapeStyle {
    let color: Color

    func resolve(in environment: EnvironmentValues) -> Color {
        environment.colorScheme == .dark ? color.mix(with: .white, by: 0.15) : color.mix(with: .black, by: 0.28)
    }
}

#Preview {
    VStack(alignment: .leading) {
        Tag(text: "Gold", color: Color(hex: "#d4a72c"))
        Tag(text: "White", color: Color(hex: "#f0f6fc"))
        Tag(text: "Narrateur")
        Tag(text: "Morte")
    }
}
