//
//  CharacterCard.swift
//  saga
//

import SwiftUI

/// Un personnage dans une liste. Sa caste colore le bord gauche, comme le dos d'un livre.
/// À placer directement dans une `List`, avec `cardList()`.
struct CharacterCard: View {
    let character: KnownCharacter
    let content: SagaContent
    /// La dernière chose apprise, ou ce qui a fait trouver le personnage.
    let detail: String?

    private static let spineWidth: CGFloat = 12

    private var sheet: CharacterSheet { character.sheet }
    private var caste: SagaContent.SheetColor? { sheet.color.flatMap(content.color(named:)) }

    var body: some View {
        NavigationLink(value: CharacterLink(id: character.id)) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    CharacterName(name: sheet.name, caste: caste)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let name = sheet.color { Tag(text: name, color: Color(of: caste)) }
                }
                if !sheet.aliases.isEmpty {
                    Text(sheet.aliases.map { "« \($0) »" }.joined(separator: ", "))
                        .font(.subheadline)
                }
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if !StatusTags.isEmpty(for: character) {
                    StatusTags(character: character).padding(.top, 4)
                }
            }
            .padding(.leading, Self.spineWidth)
            .accessibilityElement(children: .combine)
        }
        .navigationLinkIndicatorVisibility(.hidden)
        .listRowBackground(
            HStack(spacing: 0) {
                // Le minimum évite qu'une bande blanche disparaisse sur une carte blanche.
                Rectangle().fill(Color(of: caste).contrasting(atLeast: 1.4)).frame(width: Self.spineWidth)
                Color(.secondarySystemGroupedBackground)
            }
        )
    }
}

/// Le nom d'un personnage. La particule de sa caste (« au », « of ») en prend la couleur.
struct CharacterName: View {
    let name: String
    let caste: SagaContent.SheetColor?

    var body: some View {
        text.font(.system(.title3, design: .serif, weight: .semibold))
    }

    private var text: Text {
        guard let particle = caste?.particle, let range = name.range(of: " \(particle) ") else { return Text(name) }
        let styled = Text(particle).italic().fontWeight(.regular).foregroundStyle(Color(of: caste).contrasting(atLeast: 4.5))
        return Text("\(name[..<range.lowerBound]) \(styled) \(name[range.upperBound...])")
    }
}

extension View {
    /// Une liste dont chaque rangée est une carte séparée.
    func cardList() -> some View { listRowSpacing(8) }
}
