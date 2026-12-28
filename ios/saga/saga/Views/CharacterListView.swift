//
//  CharacterListView.swift
//  saga
//

import SwiftUI

/// Les personnages déjà rencontrés, en ordre alphabétique.
struct CharacterListView: View {
    let content: SagaContent
    let position: String

    var body: some View {
        CardList {
            ForEach(letters, id: \.letter) { group in
                Section(group.letter) {
                    ForEach(group.characters) {
                        CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
                    }
                }
            }
        }
        .navigationTitle("Personnages")
        #if DEBUG
        .toolbar {
            // Pour détacher ces essais du bouton du tome.
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    StyleLabView(content: content, position: position)
                } label: {
                    Label("Lab de style", systemImage: "paintpalette")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    NameTestView(content: content, position: position)
                } label: {
                    Label("Test des noms", systemImage: "ladybug")
                }
            }
        }
        #endif
    }

    private var letters: [(letter: String, characters: [KnownCharacter])] {
        let groups = Dictionary(grouping: content.characters(at: position).sortedByName()) {
            $0.sheet.name.prefix(1).folding(options: .diacriticInsensitive, locale: nil).uppercased()
        }
        return groups.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }
}
