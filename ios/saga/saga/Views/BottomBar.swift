//
//  BottomBar.swift
//  saga
//

import SwiftUI

extension View {
    /// La barre du bas, la même sur chaque écran : la loupe, l'ile et le micro.
    /// Les résultats de la recherche s'affichent par-dessus l'écran.
    ///
    /// - Parameters:
    ///   - depth: Le nombre d'écrans ouverts par-dessus la liste.
    ///   - keepsSearch: Au retour d'une fiche trouvée, montre encore les résultats plutôt que l'écran.
    func bottomBar(
        content: SagaContent, position: Binding<String>, depth: Int, keepsSearch: Bool = false,
        onOpen: @escaping (KnownCharacter) -> Void
    ) -> some View {
        modifier(BottomBar(content: content, position: position, depth: depth, keepsSearch: keepsSearch, onOpen: onOpen))
    }
}

private struct BottomBar: ViewModifier {
    let content: SagaContent
    @Binding var position: String
    let depth: Int
    let keepsSearch: Bool
    let onOpen: (KnownCharacter) -> Void

    @State private var query = ""
    @State private var isSearchOpen = false
    @State private var isListening = false

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    func body(content screen: Content) -> some View {
        screen
            .accessibilityHidden(isSearching)
            .overlay {
                if isSearching { SearchResults(query: query, content: content, position: position) }
            }
            .searchable(text: $query, isPresented: $isSearchOpen, prompt: "Nom ou surnom")
            // Une loupe, pour laisser la place à la position.
            .searchToolbarBehavior(.minimize)
            .autocorrectionDisabled()
            .toolbar {
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) {
                    PositionIsland(content: content, position: $position)
                }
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
            // Dès qu'un autre écran s'ouvre : une fois celui-ci caché, iOS rouvrirait le clavier au retour.
            .onChange(of: depth) {
                if !keepsSearch { isSearchOpen = false }
            }
            .onDisappear {
                if !keepsSearch { query = "" }
            }
    }
}

/// Les personnages trouvés parmi ceux que le lecteur connait.
private struct SearchResults: View {
    let query: String
    let content: SagaContent
    let position: String

    var body: some View {
        let results = content.search(query, at: position)
        let similar = results.isEmpty ? similarCharacters : []

        CardList {
            Section {
                ForEach(results) { result in
                    card(result.character, detail: result.otherName.map { "Aussi : \($0)" })
                }
            }
            if !similar.isEmpty {
                Section("Noms proches") {
                    ForEach(similar) { card($0) }
                }
            }
        }
        .overlay {
            // La même réponse pour un nom inventé et pour un personnage à venir.
            if results.isEmpty && similar.isEmpty {
                ContentUnavailableView(
                    "Aucun personnage connu à ce nom",
                    systemImage: "magnifyingglass",
                    description: Text("Position : \(content.label(ofPosition: position))")
                )
            }
        }
    }

    /// Pour un nom mal écrit. Trop court, il ressemblerait à n'importe quoi.
    private var similarCharacters: [KnownCharacter] {
        let name = query.trimmingCharacters(in: .whitespaces)
        return name.count < 4 ? [] : content.soundAlikes(of: name, at: position).map(\.character)
    }

    private func card(_ character: KnownCharacter, detail: String? = nil) -> some View {
        CharacterCard(character: character, content: content, detail: detail ?? character.sheet.facts.last)
    }
}
