//
//  BookMenu.swift
//  saga
//

import SwiftUI

/// Le tome du lecteur, en deux ou trois lettres au haut de l'écran. Le toucher offre les autres.
struct BookMenu: ToolbarContent {
    let content: SagaContent
    @Binding var position: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Picker("Tome", selection: bookID) {
                    ForEach(content.books) { Text($0.title).tag($0.id) }
                }
            } label: {
                Text(book?.short ?? "")
                    .fontWeight(.semibold)
                    .accessibilityLabel("Tome : \(book?.title ?? "")")
            }
        }
    }

    private var book: SagaContent.Book? { content.book(ofPosition: position) }

    /// Changer de tome amène à son début, le choix le plus prudent.
    private var bookID: Binding<String> {
        Binding {
            book?.id ?? ""
        } set: { newBook in
            guard newBook != book?.id, let start = content.sections(ofBook: newBook).first else { return }
            withAnimation { position = start }
        }
    }
}
