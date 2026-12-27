//
//  CharacterCard.swift
//  saga
//

import SwiftUI

/// Un personnage dans une liste. Sa caste colore le bord gauche, comme le dos d'un livre.
/// À placer directement dans une `CardList`.
struct CharacterCard: View {
    let character: KnownCharacter
    let content: SagaContent
    /// La dernière chose apprise, ou ce qui a fait trouver le personnage.
    let detail: String?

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
            .accessibilityElement(children: .combine)
            .card(spine: Color(of: caste))
        }
        .navigationLinkIndicatorVisibility(.hidden)
        .cardRow()
    }
}

/// Une liste de cartes. Les sections vont d'un bord à l'autre de l'écran : sinon, iOS couperait
/// chaque rangée avec son propre arrondi, qu'on ne peut pas régler.
struct CardList<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        List {
            Group { content }
                .listSectionMargins(.horizontal, 0)
        }
    }
}

extension View {
    /// Le fond et la forme d'une carte, avec une bande de couleur à gauche au besoin.
    func card(spine: Color? = nil) -> some View {
        padding(.vertical, 14)
            .padding(.horizontal, 20)
            .padding(.leading, spine == nil ? 0 : 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                HStack(spacing: 0) {
                    // Le minimum évite qu'une bande blanche disparaisse sur une carte blanche.
                    if let spine { Rectangle().fill(spine.contrasting(atLeast: 1.4)).frame(width: 12) }
                    Color(.secondarySystemGroupedBackground)
                }
            }
            .clipShape(.rect(cornerRadius: 16))
    }

    /// La rangée d'une `CardList` qui contient une carte.
    func cardRow() -> some View {
        padding(.horizontal, 16)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
