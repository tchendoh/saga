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

    /// Changer de tome ramène au chapitre où on l'avait laissé, ou à son début.
    private var bookID: Binding<String> {
        Binding {
            book?.id ?? ""
        } set: { newBook in
            guard newBook != book?.id,
                  let newPosition = Bookmarks(content: content).position(inBook: newBook, leaving: position)
            else { return }
            withAnimation { position = newPosition }
        }
    }
}
