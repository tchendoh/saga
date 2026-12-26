//
//  ContentView.swift
//  saga
//
//  Created by Eric Chandonnet on 2026-12-26.
//

import SwiftUI

struct ContentView: View {
    // Temporaire : le lecteur choisira sa position.
    private let position = "gs:c20"

    @State private var content = try? SagaContent.bundled()

    var body: some View {
        if let content {
            NavigationStack {
                CharacterListView(content: content, position: position)
                    .navigationDestination(for: CharacterLink.self) { link in
                        if let character = content.character(id: link.id, at: position) {
                            CharacterSheetView(character: character, content: content, position: position)
                        }
                    }
            }
        } else {
            ContentUnavailableView("Saga illisible", systemImage: "exclamationmark.triangle")
        }
    }
}

#Preview {
    ContentView()
}
