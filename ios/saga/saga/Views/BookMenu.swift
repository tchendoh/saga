//
//  BookMenu.swift
//  saga
//

import SwiftUI

/// La saga et le tome du lecteur, en quelques lettres au haut de l'écran : « GOT | S1 ». Le toucher offre les autres.
struct BookMenu: ToolbarContent {
    let content: SagaContent
    @Binding var position: String
    let sagas: [SagaContent]
    @Binding var sagaID: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Picker(content.medium.bookName, selection: bookID) {
                    ForEach(content.books) { Text($0.title).tag($0.id) }
                }
                if sagas.count > 1 {
                    // « Red Rising » est à la fois un tome et une saga : le titre du bloc les distingue.
                    // iOS ne l'affiche pas autour d'un Picker, d'où les Toggle, cochés de la même façon.
                    Section("Saga") {
                        ForEach(sagas, id: \.series) { saga in
                            Toggle(saga.title, isOn: Binding { saga.series == sagaID } set: { _ in sagaID = saga.series })
                        }
                    }
                }
            } label: {
                Text("\(content.short) | \(book?.short ?? "")")
                    .fontWeight(.semibold)
                    .accessibilityLabel(accessibilityLabel)
            }
        }
    }

    private var book: SagaContent.Book? { content.book(ofPosition: position) }

    /// « Red Rising, tome : Golden Son ». Le titre d'une saison dit déjà que c'en est une.
    private var accessibilityLabel: String {
        let title = book?.title ?? ""
        return "\(content.title), " + (content.medium == .tv ? title : "\(content.medium.bookName.lowercased()) : \(title)")
    }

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
