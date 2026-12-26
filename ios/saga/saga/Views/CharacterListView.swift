//
//  CharacterListView.swift
//  saga
//

import SwiftUI

/// Les personnages déjà rencontrés, en ordre alphabétique, et la recherche.
struct CharacterListView: View {
    let content: SagaContent
    let position: String

    @State private var query = ""

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        let results = isSearching ? content.search(query, at: position) : []

        List {
            if isSearching {
                ForEach(results) { result in
                    link(to: result.character, detail: result.otherName.map { "Aussi : \($0)" })
                }
            } else {
                ForEach(letters, id: \.letter) { group in
                    Section(group.letter) {
                        ForEach(group.characters) { link(to: $0) }
                    }
                }
            }
        }
        .overlay {
            // La même réponse pour un nom inventé et pour un personnage à venir.
            if isSearching && results.isEmpty {
                ContentUnavailableView(
                    "Aucun personnage connu à ce nom",
                    systemImage: "magnifyingglass",
                    description: Text("Position : \(content.label(ofPosition: position))")
                )
            }
        }
        .navigationTitle("Personnages")
        .searchable(text: $query, prompt: "Nom ou surnom")
        .autocorrectionDisabled()
        .toolbar { PositionToolbarItem(label: content.label(ofPosition: position)) }
    }

    private var letters: [(letter: String, characters: [KnownCharacter])] {
        let groups = Dictionary(grouping: content.characters(at: position).sortedByName()) {
            $0.sheet.name.prefix(1).folding(options: .diacriticInsensitive, locale: nil).uppercased()
        }
        return groups.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    private func link(to character: KnownCharacter, detail: String? = nil) -> some View {
        NavigationLink(value: CharacterLink(id: character.id)) {
            CharacterRow(
                character: character,
                color: character.sheet.color.flatMap(content.color(named:)),
                detail: detail ?? character.sheet.facts.last
            )
        }
    }
}

/// Une ligne : la caste, le nom, puis la dernière chose apprise ou ce qui a fait trouver le personnage.
private struct CharacterRow: View {
    let character: KnownCharacter
    let color: SagaContent.SheetColor?
    let detail: String?

    var body: some View {
        HStack(spacing: 12) {
            CasteSwatch(color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(character.sheet.name)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            if character.sheet.death != nil {
                Spacer()
                Text(SheetLabels.dead(gender: character.gender))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// La position du lecteur, toujours visible : rien à l'écran ne va plus loin.
struct PositionToolbarItem: ToolbarContent {
    let label: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .sharedBackgroundVisibility(.hidden)
    }
}
