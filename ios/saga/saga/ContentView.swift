//
//  ContentView.swift
//  saga
//
//  Created by Eric Chandonnet on 2026-12-26.
//

import SwiftUI

struct ContentView: View {
    // Temporaire : la liste choisira le personnage, et le lecteur sa position.
    var characterID = "sevro"
    var position = "gs:c20"

    @State private var content = try? SagaContent.bundled()

    var body: some View {
        NavigationStack {
            sheet(of: characterID)
                .navigationDestination(for: CharacterLink.self) { sheet(of: $0.id) }
        }
    }

    @ViewBuilder
    private func sheet(of id: String) -> some View {
        if let content, let character = content.character(id: id, at: position) {
            CharacterSheetView(character: character, content: content, position: position)
        } else {
            ContentUnavailableView("Fiche introuvable", systemImage: "person.slash")
        }
    }
}

#Preview("Sevro") {
    ContentView()
}

#Preview("Eo") {
    ContentView(characterID: "eo")
}
