//
//  ContentView.swift
//  saga
//
//  Created by Eric Chandonnet on 2026-12-26.
//

import SwiftUI

struct ContentView: View {
    @State private var sagas = SagaContent.allBundled()
    /// La dernière saga ouverte. Au premier lancement, celle dont les fiches sont les plus complètes.
    @AppStorage("saga") private var sagaID = "red-rising"

    var body: some View {
        if let content = sagas.first(where: { $0.series == sagaID }) ?? sagas.first {
            SagaView(content: content, sagas: sagas, sagaID: $sagaID)
                // Une autre saga repart de sa liste : une fiche ouverte n'y existe pas.
                .id(content.series)
        } else {
            ContentUnavailableView("Saga illisible", systemImage: "exclamationmark.triangle")
        }
    }
}

/// Une saga, à la position du lecteur, que l'app retient.
private struct SagaView: View {
    let content: SagaContent
    let sagas: [SagaContent]
    @Binding var sagaID: String
    @AppStorage private var savedPosition: String?
    @State private var path = NavigationPath()
    @State private var screenWidth: CGFloat = 0

    init(content: SagaContent, sagas: [SagaContent], sagaID: Binding<String>) {
        self.content = content
        self.sagas = sagas
        _sagaID = sagaID
        // Une position par saga.
        _savedPosition = AppStorage("position.\(content.series)")
    }

    /// Le début de la saga au premier lancement, ou si la position retenue n'existe plus dans le fichier.
    private var position: String {
        if let savedPosition, content.sections.contains(savedPosition) { return savedPosition }
        return content.sections.first ?? ""
    }

    var body: some View {
        NavigationStack(path: $path) {
            let current = Binding { position } set: { savedPosition = $0 }
            CharacterListView(content: content, position: position)
                .bottomBar(content: content, position: current, depth: path.count, keepsSearch: true, onOpen: open)
                .toolbar { BookMenu(content: content, position: current, sagas: sagas, sagaID: $sagaID) }
                .navigationDestination(for: CharacterLink.self) { link in
                    page(at: current) {
                        if let character = content.character(id: link.id, at: position) {
                            CharacterSheetView(character: character, content: content, position: position)
                        } else {
                            notYetKnown("Personnage pas encore rencontré", at: position)
                        }
                    }
                }
                .navigationDestination(for: GroupLink.self) { link in
                    page(at: current) {
                        if let group = content.group(id: link.id, at: position) {
                            GroupView(group: group, content: content, position: position)
                        } else {
                            notYetKnown("Groupe pas encore rencontré", at: position)
                        }
                    }
                }
                .navigationDestination(for: GroupKindLink.self) { link in
                    page(at: current) {
                        if let kind = content.groupKind(id: link.id) {
                            GroupKindView(kind: kind, content: content, position: position)
                        }
                    }
                }
        }
        .environment(\.screenWidth, screenWidth)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
    }

    private func open(_ character: KnownCharacter) {
        path.append(CharacterLink(id: character.id))
    }

    /// Un écran ouvert depuis la liste, avec le même tome en haut et la même barre au bas.
    private func page(at position: Binding<String>, @ViewBuilder _ screen: () -> some View) -> some View {
        Group(content: screen)
            .bottomBar(content: content, position: position, depth: path.count, onOpen: open)
            .toolbar { BookMenu(content: content, position: position, sagas: sagas, sagaID: $sagaID) }
    }

    /// Le lecteur a reculé avant la première apparition de ce qu'il regardait.
    private func notYetKnown(_ title: String, at position: String) -> some View {
        ContentUnavailableView(
            title,
            systemImage: "book.closed",
            description: Text("Position : \(content.label(ofPosition: position))")
        )
    }
}

#Preview {
    ContentView()
}
