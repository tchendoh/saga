//
//  ContentView.swift
//  saga
//
//  Created by Eric Chandonnet on 2026-12-26.
//

import SwiftUI

struct ContentView: View {
    @State private var content = try? SagaContent.bundled()

    var body: some View {
        if let content {
            SagaView(content: content)
        } else {
            ContentUnavailableView("Saga illisible", systemImage: "exclamationmark.triangle")
        }
    }
}

/// Une saga, à la position du lecteur, que l'app retient.
private struct SagaView: View {
    let content: SagaContent
    @AppStorage private var savedPosition: String?
    @State private var path = NavigationPath()

    init(content: SagaContent) {
        self.content = content
        // Une position par saga.
        _savedPosition = AppStorage("position.\(content.series)")
    }

    /// Nil au premier lancement, ou si la position retenue n'existe plus dans le fichier.
    private var position: String? {
        savedPosition.flatMap { content.sections.contains($0) ? $0 : nil }
    }

    var body: some View {
        NavigationStack(path: $path) {
            if let position {
                CharacterListView(
                    content: content,
                    position: position,
                    onChangePosition: { savedPosition = $0 },
                    onOpen: { path.append(CharacterLink(id: $0.id)) }
                )
                    .navigationDestination(for: CharacterLink.self) { link in
                        if let character = content.character(id: link.id, at: position) {
                            CharacterSheetView(character: character, content: content, position: position)
                        }
                    }
                    .navigationDestination(for: GroupLink.self) { link in
                        if let group = content.group(id: link.id, at: position) {
                            GroupView(group: group, content: content, position: position)
                        }
                    }
                    .navigationDestination(for: GroupKindLink.self) { link in
                        if let kind = content.groupKind(id: link.id) {
                            GroupKindView(kind: kind, content: content, position: position)
                        }
                    }
            } else {
                PositionPickerView(content: content, current: nil) { savedPosition = $0 }
            }
        }
    }
}

#Preview {
    ContentView()
}
