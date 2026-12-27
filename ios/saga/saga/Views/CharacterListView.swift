//
//  CharacterListView.swift
//  saga
//

import SwiftUI

/// Les personnages déjà rencontrés, en ordre alphabétique, et la recherche.
struct CharacterListView: View {
    let content: SagaContent
    @Binding var position: String
    let onOpen: (KnownCharacter) -> Void

    @State private var isListening = false
    @State private var query = ""

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        let results = isSearching ? content.search(query, at: position) : []
        let similar = isSearching && results.isEmpty ? similarCharacters : []

        CardList {
            if isSearching {
                Section {
                    ForEach(results) { result in
                        link(to: result.character, detail: result.otherName.map { "Aussi : \($0)" })
                    }
                }
                if !similar.isEmpty {
                    Section("Noms proches") {
                        ForEach(similar) { link(to: $0) }
                    }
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
            if isSearching && results.isEmpty && similar.isEmpty {
                ContentUnavailableView(
                    "Aucun personnage connu à ce nom",
                    systemImage: "magnifyingglass",
                    description: Text("Position : \(content.label(ofPosition: position))")
                )
            }
        }
        .navigationTitle("Personnages")
        .searchable(text: $query, prompt: "Nom ou surnom")
        // Une loupe, pour laisser la place à la position.
        .searchToolbarBehavior(.minimize)
        .autocorrectionDisabled()
        .toolbar {
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
            ToolbarSpacer(.flexible, placement: .bottomBar)
            PositionIslandItem(content: content, position: $position)
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("Parler", systemImage: "microphone") { isListening = true }
            }
        }
        .sheet(isPresented: $isListening) {
            VoiceQuestionView(content: content, position: position) { character in
                isListening = false
                onOpen(character)
            }
        }
        #if DEBUG
        .toolbar {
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

    /// Pour un nom mal écrit. Trop court, il ressemblerait à n'importe quoi.
    private var similarCharacters: [KnownCharacter] {
        let name = query.trimmingCharacters(in: .whitespaces)
        return name.count < 4 ? [] : content.soundAlikes(of: name, at: position).map(\.character)
    }

    private var letters: [(letter: String, characters: [KnownCharacter])] {
        let groups = Dictionary(grouping: content.characters(at: position).sortedByName()) {
            $0.sheet.name.prefix(1).folding(options: .diacriticInsensitive, locale: nil).uppercased()
        }
        return groups.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    private func link(to character: KnownCharacter, detail: String? = nil) -> some View {
        CharacterCard(character: character, content: content, detail: detail ?? character.sheet.facts.last)
    }
}
