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
    /// Un chevron annonce que l'étiquette ouvre une page.
    var opensPage = false
    /// Pour un lien que l'histoire a démenti.
    var isStruck = false
    /// Pour un texte qui peut dépasser la largeur de l'écran.
    var canWrap = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6)
        let ink = color.map { AnyShapeStyle($0.contrasting(atLeast: 4.5)) } ?? AnyShapeStyle(.secondary)
        HStack(spacing: 4) {
            Text(text).strikethrough(isStruck)
            if opensPage { Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true) }
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(ink)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background((color ?? .gray).opacity(0.12), in: shape)
        .overlay { shape.strokeBorder(ink.opacity(0.4)) }
        .fixedSize(horizontal: !canWrap, vertical: true)
    }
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
    /// La même teinte, foncée en mode clair ou pâlie en mode sombre, juste assez pour se détacher de la carte.
    /// Il faut 4,5 pour du texte (règle d'accessibilité WCAG).
    func contrasting(atLeast minimum: Double) -> ContrastingStyle {
        ContrastingStyle(color: self, minimum: minimum)
    }
}

nonisolated struct ContrastingStyle: ShapeStyle {
    let color: Color
    let minimum: Double

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        let isDark = environment.colorScheme == .dark
        // Le fond d'une carte : #1c1c1e en mode sombre, blanc en mode clair.
        let card = isDark ? 0.0116 : 1.0
        for amount in stride(from: 0, to: 1, by: 0.04) {
            let candidate = color.mix(with: isDark ? .white : .black, by: amount).resolve(in: environment)
            if Self.contrast(candidate.luminance, card) >= minimum { return candidate }
        }
        return (isDark ? Color.white : .black).resolve(in: environment)
    }

    static func contrast(_ first: Double, _ second: Double) -> Double {
        (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }
}

nonisolated extension Color.Resolved {
    var luminance: Double {
        0.2126 * Double(linearRed) + 0.7152 * Double(linearGreen) + 0.0722 * Double(linearBlue)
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
